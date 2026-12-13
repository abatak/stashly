# Implementation plan: feature-first architecture

Status: **done** (December 2026). Kept as a record of what changed and as the checklist for future features.

## Phase 0: Safety net
- Zip backup of `lib/`, `test/`, `integration_test/`, `tool/`, `pubspec.yaml` and `CLAUDE.md` before any move.

## Phase 1: Documentation
- `docs/architecture.md`: overview, layers, data flow, dependency rules, structure and trade-offs.
- `docs/architecture_rules.md`: strict rules (merged from the old `.cursor/rules`, without the domain layer).
- This file.
- `CLAUDE.md` points to the rules file instead of the deleted `.cursor/rules`.

## Phase 2: Remove the domain layer (depends on 0)
| Was | Now |
|---|---|
| `domain/entities/*` | `data/models/*` |
| `domain/repositories/*` | `data/repositories/*` (next to `*_impl.dart`) |
| `domain/services/*` (device interfaces) | `data/datasources/*` (next to the device implementation) |
| `reminders/domain/services/reminder_service.dart` | `reminders/data/repositories/reminder_service.dart` |
| pure helpers (`item_share_text`, `location_path_format`, `location_label_code`, `backup_manifest`, `move`, preferences) | `data/models/` |
| `search/domain/recent_searches.dart` | `search/data/repositories/recent_search_repository.dart` |
| flat `data/*.dart` files | `data/datasources/` or `data/repositories/` |

Imports were rewritten by a script that resolved each import against the old location of both files.

## Phase 3: Core regrouping (depends on 0)
`app_info` → `constants/`; `error/`, `database_errors`, `localize_failure` → `errors/`; `app_l10n` → `extensions/`; `data_changes` → `services/`; `reload_on_data_changes` → `widgets/`; accessibility, async and layout → `utils/`; date formatting → a `DateTime` extension in `extensions/`; tab re-select and scroll behaviour (used only by the app shell) → `app/`; search-only announcements → the search feature; `AccessibleProgress` → `widgets/`.

## Phase 4: Screens (depends on 2)
`presentation/pages/*_page.dart` → `presentation/screens/*_screen.dart`, `XPage` → `XScreen` (15 screens), in lib, tests and integration tests. Loose files in `presentation/` moved into `providers/` or `widgets/`.

## Phase 5: Dead code (depends on 2–4)
- Removed: `formatWeekdayDate`, `QuickAddProvider.hasReminder`, `ItemPhoto.isCover`, the gallery entry's `isMissing`, `AppRoutes.quickAddPath`.
- Removed 8 unused l10n keys from all 7 ARB files: `yourSpace`, `changePhoto`, `reminderCount`, `statItems`, `locationsPlaces`, `greetingMorning`, `greetingAfternoon`, `greetingEvening`.
- 13 identical `{loading, ready, error}` enums replaced by `core/utils/load_status.dart`.
- SQL moved out of `MoveRepositoryImpl` into the new `moving/data/datasources/move_local_data_source.dart`, like every other feature.

## Testing requirements
- `flutter analyze`: no issues.
- `flutter test`: all tests pass, including `test/core/layout/overflow_matrix_test.dart`.
- Release bundle builds and is signed with the upload key; app launches.

## Acceptance criteria
- No `domain/` folder and no `pages/` folder under `lib/features`.
- No presentation file imports `sqflite`, a `*_local_data_source.dart` or a `*_impl.dart`.
- SQL only in local data sources and `core/database/`; `sqflite` imported only in `data/` and `core/`.
- No Dart file in `lib/` over 500 lines.
- `CLAUDE.md` rules resolve to an existing file.

## Adding a new feature (checklist)
1. `lib/features/<name>/data/{models,datasources,repositories}` as needed; interface plus `_impl`.
2. Create implementations in `lib/main.dart`, expose interfaces in `lib/app/app.dart`.
3. `presentation/{providers,screens,widgets}`; status via `LoadStatus`; errors via `Failure`.
4. Route in `lib/app/router/`; path helper in `AppRoutes`.
5. Strings in all 7 ARB files, then `flutter gen-l10n`.
6. Tests mirroring the folders; add new screens to the overflow matrix.
