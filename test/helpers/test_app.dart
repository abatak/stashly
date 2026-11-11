import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/app/app.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/error/failures.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_photo_local_data_source.dart';
import 'package:stashly/features/backup/domain/backup_service.dart';
import 'package:stashly/features/items/data/datasources/item_event_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_gallery_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_photo_repository_impl.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/data/repositories/item_status_repository_impl.dart';
import 'package:stashly/features/items/domain/services/item_share.dart';
import 'package:stashly/features/items/domain/services/photo_picker.dart';
import 'package:stashly/features/labels/domain/services/label_printer.dart';
import 'package:stashly/features/labels/presentation/scanner/code_scanner.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/locations/presentation/widgets/location_tile.dart';
import 'package:stashly/features/onboarding/domain/onboarding_repository.dart';
import 'package:stashly/features/reminders/data/datasources/reminder_local_data_source.dart';
import 'package:stashly/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:stashly/features/reminders/domain/services/reminder_service.dart';
import 'package:stashly/features/settings/domain/locale_preference.dart';
import 'package:stashly/features/settings/domain/locale_settings_repository.dart';
import 'package:stashly/features/settings/domain/theme_preference.dart';
import 'package:stashly/features/settings/domain/theme_settings_repository.dart';
import 'package:stashly/features/startup/domain/repositories/app_startup_repository.dart';
import 'package:stashly/features/tags/data/datasources/tag_local_data_source.dart';
import 'package:stashly/features/tags/data/repositories/tag_repository_impl.dart';
import 'package:stashly/features/voice/domain/services/speech_service.dart';

import 'fake_backup.dart';
import 'fake_labels.dart';
import 'fake_notifications.dart';
import 'fake_photos.dart';
import 'fake_speech.dart';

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
  InMemoryLocaleSettingsRepository([this.preference = LocalePreference.system]);

  LocalePreference preference;

  @override
  Future<LocalePreference> load() async => preference;

  @override
  Future<void> save(LocalePreference preference) async {
    this.preference = preference;
  }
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

  @override
  Future<void> resetOnboarding() async {
    completed = false;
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

/// Opens the side menu from a tab screen. Icon-based, so it works in every
/// language.
Future<void> openMenu(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.menu_rounded));
  await tester.pumpAndSettle();
}

/// Opens Settings through the side menu.
Future<void> openSettings(WidgetTester tester) async {
  await openMenu(tester);
  await tester.tap(
    find.descendant(of: find.byType(Drawer), matching: findOpenSettings()),
  );
  await tester.pumpAndSettle();
}

Future<void> _openTab(WidgetTester tester, List<IconData> icons) async {
  final bar = find.byType(NavigationBar);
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
    _openTab(tester, const [Icons.search_rounded, Icons.manage_search_rounded]);

Future<void> openLocationsTab(WidgetTester tester) =>
    _openTab(tester, const [Icons.place_outlined, Icons.place_rounded]);

/// Opens Quick add from the home menu.
Future<void> openQuickAdd(WidgetTester tester) =>
    tapAndSettle(tester, find.byIcon(Icons.add_box_outlined));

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
  );
}
