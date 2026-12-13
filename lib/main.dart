import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'features/backup/data/datasources/platform_backup_files.dart';
import 'features/backup/data/datasources/zip_backup_service.dart';
import 'core/database/app_database.dart';
import 'features/items/data/datasources/device_photo_picker.dart';
import 'features/items/data/datasources/item_local_data_source.dart';
import 'features/items/data/datasources/item_photo_local_data_source.dart';
import 'features/items/data/datasources/item_event_local_data_source.dart';
import 'features/items/data/datasources/item_gallery_local_data_source.dart';
import 'features/items/data/repositories/item_photo_repository_impl.dart';
import 'features/items/data/repositories/item_repository_impl.dart';
import 'features/items/data/repositories/item_status_repository_impl.dart';
import 'features/items/data/datasources/platform_item_share.dart';
import 'features/labels/data/datasources/pdf_label_printer.dart';
import 'features/labels/presentation/scanner/camera_code_scanner.dart';
import 'features/locations/data/datasources/location_local_data_source.dart';
import 'features/locations/data/repositories/location_repository_impl.dart';
import 'features/onboarding/data/repositories/onboarding_repository_impl.dart';
import 'features/reminders/data/datasources/local_notification_service.dart';
import 'features/reminders/data/datasources/reminder_local_data_source.dart';
import 'features/reminders/data/repositories/reminder_repository_impl.dart';
import 'features/reminders/data/repositories/reminder_service.dart';
import 'features/search/data/repositories/recent_search_repository_impl.dart';
import 'features/settings/data/repositories/locale_settings_repository_impl.dart';
import 'features/settings/data/repositories/theme_settings_repository_impl.dart';
import 'features/startup/data/repositories/app_startup_repository_impl.dart';
import 'features/tags/data/datasources/tag_local_data_source.dart';
import 'features/tags/data/repositories/tag_repository_impl.dart';
import 'features/items/data/datasources/device_photo_labeler.dart';
import 'features/moving/data/repositories/move_repository_impl.dart';
import 'features/voice/data/datasources/device_speech_service.dart';
import 'features/moving/data/datasources/move_local_data_source.dart';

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
      photoLabeler: DevicePhotoLabeler(),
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
      moveRepository: MoveRepositoryImpl(MoveLocalDataSource(appDatabase)),
      onReady: FlutterNativeSplash.remove,
      animatedSplash: true,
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
