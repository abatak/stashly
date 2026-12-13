import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/app/app.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/errors/failures.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_photo_local_data_source.dart';
import 'package:stashly/features/backup/data/datasources/backup_service.dart';
import 'package:stashly/features/items/data/datasources/item_event_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_gallery_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_photo_repository_impl.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/data/repositories/item_status_repository_impl.dart';
import 'package:stashly/features/items/data/datasources/item_share.dart';
import 'package:stashly/features/items/data/datasources/photo_labeler.dart';
import 'package:stashly/features/items/data/datasources/photo_picker.dart';
import 'package:stashly/features/labels/data/datasources/label_printer.dart';
import 'package:stashly/features/labels/presentation/scanner/code_scanner.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/locations/presentation/widgets/location_tile.dart';
import 'package:stashly/features/moving/data/repositories/move_repository_impl.dart';
import 'package:stashly/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:stashly/features/reminders/data/datasources/reminder_local_data_source.dart';
import 'package:stashly/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:stashly/features/reminders/data/repositories/reminder_service.dart';
import 'package:stashly/features/settings/data/models/locale_preference.dart';
import 'package:stashly/features/settings/data/repositories/locale_settings_repository.dart';
import 'package:stashly/features/settings/data/models/theme_preference.dart';
import 'package:stashly/features/settings/data/repositories/theme_settings_repository.dart';
import 'package:stashly/features/startup/data/repositories/app_startup_repository.dart';
import 'package:stashly/features/tags/data/datasources/tag_local_data_source.dart';
import 'package:stashly/features/tags/data/repositories/tag_repository_impl.dart';
import 'package:stashly/features/voice/data/datasources/speech_service.dart';
import 'package:stashly/features/search/data/repositories/recent_search_repository.dart';
import 'package:stashly/app/shell/app_navigation_bar.dart';

import 'fake_backup.dart';
import 'fake_labels.dart';
import 'fake_notifications.dart';
import 'fake_photos.dart';
import 'fake_speech.dart';

import 'package:stashly/features/moving/data/datasources/move_local_data_source.dart';

class FakeStartupRepository implements AppStartupRepository {
  FakeStartupRepository({this.failure});

  final Failure? failure;

  @override
  Future<void> initializeLocalStorage() async {
    final failure = this.failure;
    if (failure != null) throw failure;
  }
}

/// Keeps the appearance choice in memory so widget tests never touch disk.
class InMemoryThemeSettingsRepository implements ThemeSettingsRepository {
  InMemoryThemeSettingsRepository([this.preference = ThemePreference.system]);

  ThemePreference preference;

  @override
  Future<ThemePreference> load() async => preference;

  @override
  Future<void> save(ThemePreference preference) async {
    this.preference = preference;
  }
}

class InMemoryLocaleSettingsRepository implements LocaleSettingsRepository {
  InMemoryLocaleSettingsRepository([
    this.preference = LocalePreference.fallback,
  ]);

  LocalePreference preference;

  @override
  Future<LocalePreference> load() async => preference;

  @override
  Future<void> save(LocalePreference preference) async {
    this.preference = preference;
  }
}

/// Recent searches kept in memory; [saved] is what was last stored.
class InMemoryRecentSearchRepository implements RecentSearchRepository {
  InMemoryRecentSearchRepository([this.saved = const []]);

  List<String> saved;

  @override
  Future<List<String>> load() async => saved;

  @override
  Future<void> save(List<String> searches) async => saved = searches;
}

/// In-memory onboarding flag. Defaults to completed so existing tests open Home.
class InMemoryOnboardingRepository implements OnboardingRepository {
  InMemoryOnboardingRepository({this.completed = true});

  bool completed;

  @override
  Future<bool> isCompleted() async => completed;

  @override
  Future<void> complete() async {
    completed = true;
  }
}

class RecordingItemShare implements ItemShare {
  String? lastShared;

  @override
  Future<void> share(String text) async {
    lastShared = text;
  }
}

Finder findLocationNamed(String name) =>
    find.descendant(of: find.byType(LocationTile), matching: find.text(name));

Finder findOpenSettings() => find.byIcon(Icons.settings_outlined);

/// Opens Settings from the button on Home, switching to Home first when
/// another tab is showing.
Future<void> openSettings(WidgetTester tester) async {
  if (findOpenSettings().evaluate().isEmpty) await openHomeTab(tester);
  await tester.ensureVisible(findOpenSettings());
  await tester.pumpAndSettle();
  await tester.tap(findOpenSettings());
  await tester.pumpAndSettle();
}

Future<void> _openTab(WidgetTester tester, List<IconData> icons) async {
  final bar = find.byType(AppNavigationBar);
  for (final icon in icons) {
    final tab = find.descendant(of: bar, matching: find.byIcon(icon));
    if (tab.evaluate().isEmpty) continue;
    await tester.tap(tab);
    await tester.pumpAndSettle();
    return;
  }
  fail('No tab with any of $icons');
}

Future<void> openHomeTab(WidgetTester tester) =>
    _openTab(tester, const [Icons.home_outlined, Icons.home_rounded]);

Future<void> openSearchTab(WidgetTester tester) =>
    _openTab(tester, const [Icons.search_rounded]);

Future<void> openLocationsTab(WidgetTester tester) =>
    _openTab(tester, const [Icons.place_outlined, Icons.place_rounded]);

Future<void> openHistoryTab(WidgetTester tester) =>
    _openTab(tester, const [Icons.history_rounded]);

/// Opens Quick add with the central button of the navigation bar.
Future<void> openQuickAdd(WidgetTester tester) =>
    tapAndSettle(tester, find.byKey(AppNavigationBar.stashKey));

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  if (find
      .ancestor(of: finder, matching: find.byType(Scrollable))
      .evaluate()
      .isNotEmpty) {
    await tester.ensureVisible(finder);
    await tester.pump();
  }
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The full app backed by [appDatabase], normally an in-memory test database.
/// Photos and notifications never touch the real camera, gallery, file
/// system or notification system.
Widget buildTestApp(
  AppDatabase appDatabase, {
  Failure? startupFailure,
  PhotoPicker? photoPicker,
  PhotoLabeler? photoLabeler,
  ItemPhotoLocalDataSource? photoDataSource,
  FakeNotificationService? notificationService,
  ItemShare? itemShare,
  SpeechService? speechService,
  ThemeSettingsRepository? themeSettingsRepository,
  LocaleSettingsRepository? localeSettingsRepository,
  OnboardingRepository? onboardingRepository,
  CodeScanner? codeScanner,
  LabelPrinter? labelPrinter,
  BackupService? backupService,
  RecentSearchRepository? recentSearchRepository,
  VoidCallback? onReady,
  Key? key,
}) {
  final locations = LocationRepositoryImpl(
    LocationLocalDataSource(appDatabase),
  );
  final itemDataSource = ItemLocalDataSource(appDatabase);
  final photoFiles = photoDataSource ?? InMemoryItemPhotoDataSource();
  final gallery = ItemGalleryLocalDataSource(appDatabase);
  final items = ItemRepositoryImpl(
    itemDataSource,
    photoDataSource: photoFiles,
    galleryDataSource: gallery,
  );
  final itemStatus = ItemStatusRepositoryImpl(
    itemDataSource,
    ItemEventLocalDataSource(appDatabase),
  );
  final reminders = ReminderRepositoryImpl(
    ReminderLocalDataSource(appDatabase),
  );
  final tags = TagRepositoryImpl(TagLocalDataSource(appDatabase));
  final notifications = notificationService ?? FakeNotificationService();
  return StashlyApp(
    key: key,
    startupRepository: FakeStartupRepository(failure: startupFailure),
    locationRepository: locations,
    itemRepository: items,
    itemStatusRepository: itemStatus,
    itemPhotoRepository: ItemPhotoRepositoryImpl(gallery, photoFiles),
    photoPicker: photoPicker ?? FakePhotoPicker(),
    photoLabeler: photoLabeler ?? FakePhotoLabeler(),
    reminderService: ReminderService(
      reminders,
      items,
      locations,
      notifications,
    ),
    reminderRepository: reminders,
    tagRepository: tags,
    itemShare: itemShare ?? RecordingItemShare(),
    notificationService: notifications,
    themeSettingsRepository:
        themeSettingsRepository ?? InMemoryThemeSettingsRepository(),
    localeSettingsRepository:
        localeSettingsRepository ?? InMemoryLocaleSettingsRepository(),
    onboardingRepository:
        onboardingRepository ?? InMemoryOnboardingRepository(),
    speechService: speechService ?? FakeSpeechService(),
    codeScanner: codeScanner ?? FakeCodeScanner(),
    labelPrinter: labelPrinter ?? RecordingLabelPrinter(),
    backupService: backupService ?? FakeBackupService(),
    recentSearchRepository:
        recentSearchRepository ?? InMemoryRecentSearchRepository(),
    moveRepository: MoveRepositoryImpl(MoveLocalDataSource(appDatabase)),
    onReady: onReady,
  );
}
