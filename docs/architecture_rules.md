# Architecture rules

Strict rules for all code in Stashly. See [architecture.md](architecture.md) for the reasoning.

## General
- Flutter/Dart best practices; prefer simple, maintainable solutions over abstractions.
- Search the project before creating a class, widget, service or utility; reuse what exists.
- Do not add dependencies, state-management libraries or architectural layers without explicit approval.
- Ask when a requirement is materially unclear and affects architecture, data, security or business logic; do not ask when one obvious, safe implementation exists.
- Make the smallest safe change; preserve working behaviour. Delete functionality only when it is confirmed unused or explicitly requested.
- Every Dart file stays **under 500 lines** (aim for under 300).
- Remove unused imports, dead code, debug prints and duplication after refactoring.
- Do not edit generated files (`lib/core/localizations/app_localizations*.dart`) by hand; run `flutter gen-l10n`.
- `flutter analyze` must be clean and `flutter test` must pass before work is done.

## Layer boundaries
| From | May import | Must not import |
|---|---|---|
| `features/*/presentation` | own and other features' `data/models` and repository/data-source **interfaces**, `core` | `*_impl.dart`, `*_local_data_source.dart`, device implementations, `sqflite`, plugins |
| `features/*/data` | own feature, other features' `data/models` and interfaces, `core` | any `presentation/` |
| `core` | `core`, Flutter, packages | `features/`, `app/` |
| `app` | everything | — |

- Widgets: UI, layout, interaction and rendering state only. No SQL, file access, plugin calls or business rules.
- Providers: UI state and coordination. They call repositories, never data sources' SQL or plugins directly.
- Repository interfaces must not mention sqflite or any storage detail.
- SQL lives only in `*_local_data_source.dart` and `core/database/`. Always parameterised (`?`), never string-concatenated. Repository implementations may import `sqflite` only to catch `DatabaseException`.
- Device plugins (camera, speech, notifications, picker, printing, share) live only in data sources. Exception: `labels/presentation/scanner/`, whose plugin is a camera widget.
- Implementations are created only in `lib/main.dart` (and tests) and injected through `Provider` in `lib/app/app.dart`. Never instantiate a repository or service in a widget.
- Code goes into `core` only when at least two features use it. `core` is not a dumping ground.

## State management
- Provider + `ChangeNotifier` only. No Bloc, Riverpod, GetX, MobX, Redux.
- One provider per screen or concern; keep providers small and focused.
- Use `LoadStatus` (`core/utils/load_status.dart`) for loading/ready/error. A feature defines its own status enum only when it needs other states (for example `MoveStatus.gone`).
- Providers keep the user-facing `errorMessage` next to the status; actions that can fail return the failure message (`Future<String?>`) for the screen to show.
- Guard `notifyListeners()` after dispose; dispose controllers, listeners and subscriptions that the provider owns.
- Minimise rebuilds with `context.select`, `Selector`, `Consumer` or `ValueListenableBuilder`.

## Error handling
- Expected errors are `Failure` subclasses (`core/errors/failures.dart`): `DatabaseFailure`, `ValidationFailure`, `NotFoundFailure`, `StorageFailure`, `PermissionFailure`, `SpeechFailure`, `NotificationFailure`, `UnknownFailure`.
- Repositories and data sources convert technical errors (sqflite, IO, platform) into `Failure`s with safe English messages. Technical details never reach users.
- Providers catch `Failure` (not `Object`) and set `LoadStatus.error` + `errorMessage`.
- Widgets show messages through `localizeMessage`/`localizeFailure` and the shared widgets (`StatusMessage`, `FeedbackMessages`, `FormErrorText`).
- No empty catch blocks; no silently ignored failures. Log with `dart:developer` `log` and never log item names, notes, locations or photos.

## UI
- Use theme tokens (`AppColors`, `AppSpacing`, `AppTheme`); no hard-coded colours, sizes or durations.
- No RenderFlex overflow from 320×568 to tablet, portrait and landscape, text scale up to 2.0, keyboard open, all 7 languages, light and dark. New screens are added to `test/core/layout/overflow_matrix_test.dart`.
- Respect safe areas and keyboard insets (`pageScrollPadding`). Text in rows uses `Flexible`/`Expanded` with `maxLines`/ellipsis.
- Animations go through `motionAware`. Use adaptive widgets (`AlertDialog.adaptive`, `Switch.adaptive`, ...).
- Every user-visible string goes into all 7 ARB files.
- Lazy builders for long lists; nothing expensive in `build()`.
- Navigation only through `AppRoutes` and `lib/app/router/`.

## Data and database
- Local-first: core features work offline. No network calls without explicit approval.
- Schema changes go through `core/database/database_migrations.dart` and never destroy user data.
- Store relative file references, never absolute device paths; keep files inside app storage.

## Security
- Treat scanned codes, deep links and imported backups as untrusted. Accept only `stashly://open/...`, validate ids, never open URLs from a scanned code.
- Request permissions only when the user starts the feature; handle "permanently denied" by offering system settings.
- No secrets or signing credentials in source. Release builds are signed with the upload key, never the debug key. Debug-only code is behind `kDebugMode`.

## Naming
- Files `snake_case.dart`; types `UpperCamelCase`; members `lowerCamelCase`.
- Screens: `x_screen.dart` / `XScreen`. Providers: `x_provider.dart` / `XProvider`.
- Repositories: interface `x_repository.dart` / `XRepository`, implementation `x_repository_impl.dart` / `XRepositoryImpl`.
- Data sources: `x_local_data_source.dart` / `XLocalDataSource` for SQLite; device wrappers as interface `x.dart` plus `device_x.dart` / `platform_x.dart`.
- Models are nouns without suffixes (`Item`, `Location`, `Move`).

## Testing
- Tests mirror `lib/`: `test/features/<feature>/{data,presentation}/`, `test/core/...`, `test/app/...`.
- **Repositories and data sources:** against the in-memory SQLite database (`test/helpers/test_database.dart`), including failure mapping.
- **Models:** mapping (`fromMap`/`toMap`) and value logic.
- **Providers:** state transitions (loading → ready/error) with fakes from `test/helpers/`.
- **Widgets:** critical flows (add, edit, move, delete, search an item; create locations; backup; moving mode; onboarding) through `buildTestApp`.
- **Layout:** the overflow matrix test.
- No tests that only raise coverage.
