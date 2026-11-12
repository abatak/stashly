import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'features/backup/data/platform_backup_files.dart';
import 'features/backup/data/zip_backup_service.dart';
import 'core/database/app_database.dart';
import 'features/items/data/datasources/device_photo_picker.dart';
import 'features/items/data/datasources/item_local_data_source.dart';
import 'features/items/data/datasources/item_photo_local_data_source.dart';
import 'features/items/data/datasources/item_event_local_data_source.dart';
import 'features/items/data/datasources/item_gallery_local_data_source.dart';
import 'features/items/data/repositories/item_photo_repository_impl.dart';
import 'features/items/data/repositories/item_repository_impl.dart';
import 'features/items/data/repositories/item_status_repository_impl.dart';
import 'features/items/data/services/platform_item_share.dart';
import 'features/labels/data/pdf_label_printer.dart';
import 'features/labels/presentation/scanner/camera_code_scanner.dart';
import 'features/locations/data/datasources/location_local_data_source.dart';
import 'features/locations/data/repositories/location_repository_impl.dart';
import 'features/onboarding/data/onboarding_repository_impl.dart';
import 'features/reminders/data/datasources/local_notification_service.dart';
import 'features/reminders/data/datasources/reminder_local_data_source.dart';
import 'features/reminders/data/repositories/reminder_repository_impl.dart';
import 'features/reminders/domain/services/reminder_service.dart';
import 'features/search/data/recent_search_repository_impl.dart';
import 'features/settings/data/locale_settings_repository_impl.dart';
import 'features/settings/data/theme_settings_repository_impl.dart';
import 'features/startup/data/repositories/app_startup_repository_impl.dart';
import 'features/tags/data/datasources/tag_local_data_source.dart';
import 'features/tags/data/repositories/tag_repository_impl.dart';
import 'features/voice/data/device_speech_service.dart';

void main() {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  // The launch screen stays until StashlyApp knows what to show first.
  FlutterNativeSplash.preserve(widgetsBinding: binding);

  final appDatabase = AppDatabase();
  final locationRepository = LocationRepositoryImpl(
    LocationLocalDataSource(appDatabase),
  );
  final itemDataSource = ItemLocalDataSource(appDatabase);
  final photoFiles = ItemPhotoLocalDataSource();
  final gallery = ItemGalleryLocalDataSource(appDatabase);
  final itemRepository = ItemRepositoryImpl(
    itemDataSource,
    photoDataSource: photoFiles,
    galleryDataSource: gallery,
  );
  final itemPhotoRepository = ItemPhotoRepositoryImpl(gallery, photoFiles);
  final itemStatusRepository = ItemStatusRepositoryImpl(
    itemDataSource,
    ItemEventLocalDataSource(appDatabase),
  );
  final reminderRepository = ReminderRepositoryImpl(
    ReminderLocalDataSource(appDatabase),
  );
  final tagRepository = TagRepositoryImpl(TagLocalDataSource(appDatabase));
  final notificationService = LocalNotificationService();
  final reminderService = ReminderService(
    reminderRepository,
    itemRepository,
    locationRepository,
    notificationService,
  );
  // Not awaited: the app starts without waiting, and works if this fails.
  unawaited(notificationService.initialize());

  runApp(
    StashlyApp(
      startupRepository: AppStartupRepositoryImpl(
        appDatabase,
        housekeeping: itemRepository.purgeExpiredTrash,
      ),
      locationRepository: locationRepository,
      itemRepository: itemRepository,
      itemStatusRepository: itemStatusRepository,
      itemPhotoRepository: itemPhotoRepository,
      photoPicker: DevicePhotoPicker(),
      reminderService: reminderService,
      reminderRepository: reminderRepository,
      tagRepository: tagRepository,
      itemShare: PlatformItemShare(),
      notificationService: notificationService,
      themeSettingsRepository: ThemeSettingsRepositoryImpl(),
      localeSettingsRepository: LocaleSettingsRepositoryImpl(),
      onboardingRepository: OnboardingRepositoryImpl(),
      speechService: DeviceSpeechService(),
      codeScanner: CameraCodeScanner(),
      labelPrinter: PdfLabelPrinter(),
      recentSearchRepository: RecentSearchRepositoryImpl(),
      onReady: FlutterNativeSplash.remove,
      backupService: ZipBackupService(
        database: appDatabase,
        reminders: reminderService,
        documentsDirectory: getApplicationDocumentsDirectory,
        temporaryDirectory: getTemporaryDirectory,
        share: shareBackupFile,
        pick: pickBackupFile,
      ),
    ),
  );
}
