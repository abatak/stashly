# Stashly

Stashly is a local-first Android app for remembering where your things are. You build a tree of places (room → shelf → box), store items in them, and find any item again in seconds by searching, speaking, browsing or scanning a QR label. Everything stays on the phone: no account, no cloud, no network calls.

## Features

- **Places in a tree:** Rooms, furniture, shelves and boxes nested as deep as you need, each with its full path (for example "Garage › Metal shelf › Camping box").
- **Items with details:** Photos, tags, notes, a status (in place, lent out, missing) and who an item was lent to.
- **Quick add:** Add an item in a few taps, with on-device photo label suggestions from Google ML Kit.
- **Search:** Searches item names, tags, notes and places at once, and remembers recent searches.
- **Voice search:** Ask "where is my drill?" and get the answer.
- **QR labels:** Print a QR label for a box or shelf, or save it as a PDF. Scanning it later opens that place in the app.
- **Moving mode:** Create numbered boxes for a move, fill them, and tick them off as you unpack. Empty unpacked boxes are cleaned up afterwards.
- **Reminders:** Local notifications, for example to get back something you lent out.
- **History and trash:** See what changed recently. Deleted items go to the trash and can be restored.
- **Backup and restore:** Export the database and photos to one zip file and import it again on any phone.
- **Sharing:** Share where an item is as plain text.
- **Onboarding:** A short walkthrough that can be skipped and watched again from Settings.
- **7 languages:** English, German, French, Croatian, Japanese, Russian and Chinese.
- **Light and dark theme:** Follows the phone or can be set by hand.
- **Accessibility:** Respects reduced motion, large text up to 2× and screen readers.

## Architecture & Design

The project uses a **feature-first architecture** with two layers inside each feature plus a shared core. There is deliberately no domain layer. The full description is in [docs/architecture.md](docs/architecture.md), and the rules are in [docs/architecture_rules.md](docs/architecture_rules.md).

- **Presentation:**
  - Flutter widgets and screens.
  - `ChangeNotifier` providers that hold UI state and call repositories.
- **Data:**
  - Models.
  - Repository interfaces and their implementations.
  - Local data sources: SQLite queries and device plugins such as the camera, speech, notifications and printing.
- **Core:**
  - Shared theme tokens and the database connection with its migrations.
  - Error types (`Failure`), extensions, utilities and shared widgets.
- **Data flow:** Widget → Provider → Repository interface → Repository implementation → Data source.
- **App:**
  - Dependencies are wired by hand in `lib/main.dart` and provided through `MultiProvider`.
  - All routes are defined in one place with `go_router`.

```
lib/
  app/        app setup, router, tab shell, splash
  core/       constants, database, errors, extensions, localizations, services, theme, utils, widgets
  features/
    <feature>/
      data/          models, datasources, repositories
      presentation/  providers, screens, widgets
```

## Technical Stack

- **Language:** Dart (Flutter 3.47, Dart 3.13) with native Kotlin for on-device photo labelling.
- **UI:** Material 3 with adaptive widgets.
- **State management:** `provider` + `ChangeNotifier`.
- **Navigation:** `go_router` with a `StatefulShellRoute` for the bottom tabs.
- **Local database:** `sqflite` with versioned migrations.
- **Photos:** `image_picker`, stored inside the app's own storage.
- **Photo label suggestions:** Google ML Kit Image Labeling, on the device.
- **QR codes:** `qr_flutter` to draw them and `mobile_scanner` to scan them.
- **Printing and PDF:** `pdf` and `printing`.
- **Voice:** `speech_to_text`.
- **Notifications:** `flutter_local_notifications` with `timezone`.
- **Backup:** `archive` for the zip, and `file_selector` to pick and save it.
- **Sharing:** `share_plus`.
- **Permissions:** `permission_handler`, asked only when a feature is first used.
- **Localisation:** `flutter_localizations` and `intl` with ARB files for 7 languages.
- **Splash and icon:** `flutter_native_splash` and `flutter_launcher_icons`.

## Testing

- **Unit tests:**
  - Models, repositories and data sources.
  - Repositories and data sources run against an in-memory SQLite database (`sqflite_common_ffi`).
- **Provider tests:** State changes (loading → ready/error) using fake repositories and services.
- **Widget tests:** The main flows, such as adding, editing, moving, deleting and searching items, places, backup, moving mode and onboarding.
- **Layout test:** An overflow matrix checks every screen at several things:
  - Sizes from 320×568 up to tablet, in portrait and landscape.
  - Text scale up to 2.0, and with the keyboard open.
  - All 7 languages, in light and dark theme.
- **Integration tests:** Run on a real device with `integration_test`, for example the ML Kit photo labelling.

```sh
flutter analyze
flutter test
```

## Installation & Setup

1. Install Flutter 3.47 or newer.
2. Clone the repository.
3. Open the project in Android Studio or VS Code.
4. Fetch the packages:
   ```sh
   flutter pub get
   ```
5. Generate the translations:
   ```sh
   flutter gen-l10n
   ```
6. Run the app on an Android device or emulator:
   ```sh
   flutter run
   ```

No API keys are needed: the app works completely offline.

**Release builds:**
- A release bundle needs an upload key. Create `android/key.properties` with these values:
  ```properties
  storePassword=...
  keyPassword=...
  keyAlias=...
  storeFile=/path/to/upload-keystore.jks
  ```
- Then build the bundle:
  ```sh
  flutter build appbundle --release
  ```
- Never commit `key.properties` or the keystore.
