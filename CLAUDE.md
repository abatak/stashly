# Stashly

Local-first Flutter app (Android + iOS) for remembering where physical belongings are stored. Users build a tree of locations (room → shelf → box), store items in them with photos, tags, notes and reminders, and find them again by search, voice, browsing or scanning a QR label stuck on a box or shelf.

## Stack

- Flutter 3.47 / Dart 3.13, Material 3 with adaptive iOS behaviour
- State: `provider` + `ChangeNotifier` (no other state libraries)
- Routing: `go_router` (all routes in `lib/app/router/`)
- Storage: `sqflite` (schema and migrations in `lib/core/database/`), photos under app documents
- Localisation: 7 languages (en, de, fr, hr, ja, ru, zh) in `lib/l10n/*.arb`. Every new string goes into all 7 files.

## Layout

- `lib/core/`: theme (`AppColors`, `AppSpacing`, `AppTheme`), shared glass widgets, accessibility helpers, database, failures
- `lib/features/<feature>/{data,domain,presentation}`: Widget → Provider → Repository interface → Repository impl → Data source
- `lib/main.dart` wires dependencies by hand; `lib/app/app.dart` exposes them through `MultiProvider`
- `test/helpers/` has the in-memory database, fake services and `test_app.dart`

## Commands

```sh
flutter gen-l10n      # after editing any .arb file
flutter analyze       # must be clean
flutter test          # must pass, including test/core/layout/overflow_matrix_test.dart
```

## UI expectations

- No RenderFlex overflow at any supported size: 320×568 up to tablet, portrait and landscape, text scale up to 2.0, keyboard open, all 7 languages, light and dark theme. Add new screens to the overflow matrix test.
- Use theme and `AppColors`/`AppSpacing` tokens. Do not hard-code colours, sizes or durations.
- Respect safe areas and keyboard insets. Rows that hold text need `Flexible`/`Expanded` plus `maxLines`/ellipsis.
- Animations go through `motionAware` so reduced-motion settings are respected.
- Use adaptive widgets (`AlertDialog.adaptive`, `Switch.adaptive`, `CircularProgressIndicator.adaptive`) so iOS feels native.

## Project rules

@.cursor/rules/00-general.mdc
@.cursor/rules/01-arhitecture.mdc
@.cursor/rules/02-state_managment.mdc
@.cursor/rules/03-widgets-ui.mdc
@.cursor/rules/04-database.mdc
@.cursor/rules/05-error-handling.mdc
@.cursor/rules/06-performance.mdc
@.cursor/rules/07-theme.mdc
@.cursor/rules/08-testing.mdc
@.cursor/rules/09-security.mdc
