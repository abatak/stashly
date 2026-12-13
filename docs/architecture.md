# Stashly architecture

Stashly is a local-first Flutter app: everything is stored on the device (SQLite plus photo files), and the app works fully offline. The code is organised **feature-first** with three areas, **Presentation**, **Data** and **Core**, plus a thin **App** shell. There is deliberately **no domain layer**: models and repository interfaces live in each feature's data layer, which keeps the number of files and indirections small without mixing UI and storage.

## Project structure

```
lib/
  main.dart              Creates every data source, repository and service once and passes them to StashlyApp.
  app/
    app.dart             MultiProvider (dependency injection), MaterialApp.router, themes, startup.
    router/              GoRouter: app_routes.dart (paths), app_router.dart (all routes, onboarding redirect).
    shell/               Tab shell (Home, Search, Places, History), floating navigation bar, tab re-select.
    splash/              Splash overlay shown until startup is ready.
  core/                  Shared by several features. Nothing feature-specific.
    constants/           Fixed facts (AppInfo).
    database/            AppDatabase (sqflite connection) and migrations.
    errors/              Failure hierarchy, sqflite error mapping, failure localisation.
    localizations/       ARB files (7 languages) and the generated AppLocalizations.
    extensions/          context.l10n; DateTime labels (toDateLabel, toDayLabel, toTimeLabel, toAgeLabel).
    services/            DataChanges: app-wide "stored data changed" signal.
    theme/               AppColors, AppSpacing, AppTheme, text theme, theme transition.
    utils/               LoadStatus, record ids and clock, motionAware and screen-reader
                         helpers, page insets.
    widgets/             Reusable widgets: glass card/button/input, dialogs, status messages, etc.
  features/<feature>/
    data/
      models/            Immutable data classes and value types (Item, Location, Move, ...).
      datasources/       Talk to SQLite, files, notifications, camera, speech, printing, share sheet.
      repositories/      Repository interfaces and their implementations.
    presentation/
      providers/         ChangeNotifier state for one screen or one concern.
      screens/           Full-screen routes (XScreen).
      widgets/           Widgets used by this feature's screens.
```

Features: `backup`, `history`, `home`, `items`, `labels`, `locations`, `moving`, `onboarding`, `reminders`, `search`, `settings`, `startup`, `tags`, `trash`, `voice`. Folders a feature does not need are left out (for example `history`, `home` and `trash` have only `presentation/`, because they read data through other features' repositories).

## Layers and responsibilities

### Presentation
- **Screens and widgets** lay out UI, handle input and render provider state. They never touch SQLite, files or plugins directly.
- **Providers** (`ChangeNotifier`) hold UI state: loading/ready/error (`LoadStatus`), form fields, busy flags, and the user-facing error message. They call **repository interfaces** (or data-source interfaces for device features such as the photo picker) and catch `Failure`.
- Widgets read state with `context.select`, `Selector`, `Consumer` or `ValueListenableBuilder` so only what changed rebuilds.

### Data
- **Models** are plain immutable Dart classes with `fromMap`/`toMap` where they are stored.
- **Data sources** contain all platform-specific code: SQL (`*_local_data_source.dart`), files, `flutter_local_notifications`, `speech_to_text`, `image_picker`, `printing`, `share_plus`. A data source that wraps a device feature has a small interface (`photo_picker.dart`) next to its implementation (`device_photo_picker.dart`), so tests can use fakes.
- **Repositories** expose what the app needs (`ItemRepository`, `LocationRepository`, ...). The interface (`item_repository.dart`) knows nothing about sqflite; the implementation (`item_repository_impl.dart`) uses data sources and converts technical errors into `Failure`s.
- **Coordinating repositories** such as `ReminderService` (database plus device notifications, with rollback) also live in `data/repositories/`.

### Core
Code moves into core only when at least two features use it. Theme tokens, the database connection, the failure types and the shared widgets are the main examples.

### App
Composition only: dependency injection, routing, the tab shell and the splash. No business rules.

## Data flow

```
Widget ──reads/calls──▶ Provider ──▶ Repository interface
                                          │ (implemented by)
                                          ▼
                               Repository implementation ──▶ Data source ──▶ SQLite / files / plugin
```

Errors flow back the other way: a data source throws (for example `DatabaseException`), the repository maps it to a `Failure` with a safe English message, the provider stores `LoadStatus.error` plus `failure.message`, and the widget shows it through `localizeMessage` / `localizeFailure` and a shared status widget.

When one screen changes data that another open screen shows (undo from a snackbar, restore from backup), it calls `DataChanges.changed()`; screens wrapped in `ReloadOnDataChanges` reload.

## Dependency rules

1. `presentation` → own `data/models` and `data/repositories` interfaces, other features' **models and interfaces**, `core`.
2. `data` → own feature, other features' models and interfaces, `core`. Never `presentation` (except for the `ui`-free Flutter foundation types).
3. `core` → nothing in `features/` or `app/`.
4. `app` → anything (it wires everything).
5. SQL is written only in `*_local_data_source.dart` and `core/database/`. `sqflite` is imported only in the data layer and `core` (repository implementations import it only to catch `DatabaseException`). Only data sources import device plugins. Exception: `labels/presentation/scanner/`, because the scanner plugin *is* a camera preview widget.
6. Repository implementations and data-source implementations are referenced only from `lib/main.dart` (and tests).

## Dependency injection

`lib/main.dart` builds every data source, repository and service once and passes them to `StashlyApp`. `lib/app/app.dart` exposes them with `Provider<Interface>.value(...)`, so widgets and providers obtain them with `context.read<ItemRepository>()` and never construct them. Tests build the same app with in-memory or fake implementations (`test/helpers/test_app.dart`).

## Navigation

All routes are in `lib/app/router/`. Screens navigate with `context.go/push(AppRoutes.x)` and the helpers in `AppRoutes` (never hand-built strings). The only redirect is the first-launch onboarding; there are no accounts, so there are no auth redirects. The four tabs are a `StatefulShellRoute` that keeps each tab's stack.

## Decisions and trade-offs

- **No domain layer.** Fewer files and hops; the trade-off is that features import each other's `data/models`, which is allowed and documented instead of hidden behind duplicate entities.
- **Interfaces stay** for repositories and device data sources because tests rely on fakes and a remote source may be added later. Simple helpers do not get interfaces.
- **One `core/errors/`** instead of separate `errors/` and `exceptions/`: `Failure` is a single sealed hierarchy that implements `Exception`.
- **Theme in `core/theme/`, not `app/theme/`**, because it is a shared design system, not app wiring.
- **`core/database/` is its own folder** so every sqflite-specific shared piece is in one place.
