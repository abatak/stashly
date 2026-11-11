import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/accessibility/app_accessibility.dart';
import '../core/l10n/app_l10n.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/state/data_changes.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_transition.dart';
import '../features/backup/domain/backup_service.dart';
import '../features/items/domain/repositories/item_photo_repository.dart';
import '../features/items/domain/repositories/item_repository.dart';
import '../features/items/domain/repositories/item_status_repository.dart';
import '../features/items/domain/services/item_share.dart';
import '../features/items/domain/services/photo_picker.dart';
import '../features/labels/domain/services/label_printer.dart';
import '../features/labels/presentation/scanner/code_scanner.dart';
import '../features/locations/domain/repositories/location_repository.dart';
import '../features/onboarding/domain/onboarding_repository.dart';
import '../features/onboarding/presentation/providers/onboarding_provider.dart';
import '../features/reminders/data/datasources/local_notification_service.dart';
import '../features/reminders/domain/repositories/reminder_repository.dart';
import '../features/reminders/domain/services/notification_service.dart';
import '../features/reminders/domain/services/reminder_service.dart';
import '../features/settings/domain/locale_settings_repository.dart';
import '../features/settings/domain/theme_settings_repository.dart';
import '../features/settings/presentation/providers/locale_settings_provider.dart';
import '../features/settings/presentation/providers/theme_settings_provider.dart';
import '../features/startup/domain/repositories/app_startup_repository.dart';
import '../features/startup/presentation/providers/app_startup_provider.dart';
import '../features/tags/domain/repositories/tag_repository.dart';
import '../features/voice/domain/services/speech_service.dart';
import 'router/app_router.dart';
import 'router/app_routes.dart';

class StashlyApp extends StatefulWidget {
  const StashlyApp({
    required this.startupRepository,
    required this.locationRepository,
    required this.itemRepository,
    required this.itemStatusRepository,
    required this.itemPhotoRepository,
    required this.photoPicker,
    required this.reminderService,
    required this.reminderRepository,
    required this.tagRepository,
    required this.itemShare,
    required this.notificationService,
    required this.themeSettingsRepository,
    required this.localeSettingsRepository,
    required this.onboardingRepository,
    required this.speechService,
    required this.codeScanner,
    required this.labelPrinter,
    required this.backupService,
    super.key,
  });

  final AppStartupRepository startupRepository;
  final LocationRepository locationRepository;
  final ItemRepository itemRepository;
  final ItemStatusRepository itemStatusRepository;
  final ItemPhotoRepository itemPhotoRepository;
  final PhotoPicker photoPicker;
  final ReminderService reminderService;
  final ReminderRepository reminderRepository;
  final TagRepository tagRepository;
  final ItemShare itemShare;
  final NotificationService notificationService;
  final ThemeSettingsRepository themeSettingsRepository;
  final LocaleSettingsRepository localeSettingsRepository;
  final OnboardingRepository onboardingRepository;
  final SpeechService speechService;
  final CodeScanner codeScanner;
  final LabelPrinter labelPrinter;
  final BackupService backupService;

  @override
  State<StashlyApp> createState() => _StashlyAppState();
}

class _StashlyAppState extends State<StashlyApp> {
  late final OnboardingProvider _onboarding;
  late final GoRouter _router;
  StreamSubscription<String>? _openedReminders;

  @override
  void initState() {
    super.initState();
    _onboarding = OnboardingProvider(widget.onboardingRepository)..load();
    _router = createAppRouter(onboarding: _onboarding);
    _openedReminders = widget.notificationService.openedItemIds.listen(
      _openItem,
    );
    unawaited(widget.notificationService.takeLaunchItemId().then(_openItem));
  }

  void _openItem(String? itemId) {
    if (itemId == null || !mounted) return;
    _router.push(AppRoutes.itemPath(itemId));
  }

  @override
  void dispose() {
    _openedReminders?.cancel();
    _router.dispose();
    _onboarding.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<LocationRepository>.value(value: widget.locationRepository),
        Provider<ItemRepository>.value(value: widget.itemRepository),
        Provider<ItemStatusRepository>.value(
          value: widget.itemStatusRepository,
        ),
        Provider<ItemPhotoRepository>.value(value: widget.itemPhotoRepository),
        Provider<PhotoPicker>.value(value: widget.photoPicker),
        Provider<ReminderService>.value(value: widget.reminderService),
        Provider<ReminderRepository>.value(value: widget.reminderRepository),
        Provider<TagRepository>.value(value: widget.tagRepository),
        Provider<ItemShare>.value(value: widget.itemShare),
        Provider<SpeechService>.value(value: widget.speechService),
        Provider<CodeScanner>.value(value: widget.codeScanner),
        Provider<LabelPrinter>.value(value: widget.labelPrinter),
        Provider<BackupService>.value(value: widget.backupService),
        ChangeNotifierProvider(
          create: (_) =>
              AppStartupProvider(widget.startupRepository)..initialize(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ThemeSettingsProvider(widget.themeSettingsRepository)..load(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              LocaleSettingsProvider(widget.localeSettingsRepository)..load(),
        ),
        ChangeNotifierProvider<OnboardingProvider>.value(value: _onboarding),
        ChangeNotifierProvider(create: (_) => DataChanges()),
      ],
      child: _ThemedApp(
        router: _router,
        reminderService: widget.reminderService,
        notificationService: widget.notificationService,
      ),
    );
  }
}

class _ThemedApp extends StatelessWidget {
  const _ThemedApp({
    required this.router,
    required this.reminderService,
    required this.notificationService,
  });

  final GoRouter router;
  final ReminderService reminderService;
  final NotificationService notificationService;

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select((ThemeSettingsProvider p) => p.themeMode);
    final locale = context.select((LocaleSettingsProvider p) => p.locale);
    final onboardingReady = context.select((OnboardingProvider p) => p.isReady);

    return ThemeTransition(
      builder: (context, revealing) => MaterialApp.router(
        title: 'Stashly',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        // During a reveal the new theme must be in place at once; otherwise
        // (for example when the system switches) colours blend smoothly.
        themeAnimationDuration: revealing
            ? Duration.zero
            : motionAware(context, AppSpacing.theme),
        routerConfig: router,
        builder: (context, child) {
          final l10n = AppLocalizations.of(context);
          reminderService.copy = ReminderCopy(
            title: l10n.stashlyReminder,
            rememberItem: l10n.rememberItem,
            itemLine: l10n.notificationItem,
            locationLine: l10n.notificationLocation,
          );
          final notifications = notificationService;
          if (notifications is LocalNotificationService) {
            notifications.channelName = l10n.remindersChannel;
            notifications.channelDescription = l10n.remindersChannelDescription;
          }

          Widget body = child ?? const SizedBox.shrink();
          if (!onboardingReady) {
            body = AccessibleProgress(label: l10n.loading);
          }
          // Large text stays supported up to 2x; beyond that layouts would
          // only show a few words per line. Side insets keep content clear of
          // the notch in landscape while the gradient still fills the screen.
          return MediaQuery.withClampedTextScaling(
            maxScaleFactor: AppSpacing.maxTextScale,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: AppColors.of(context).canvasGradient,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppColors.of(context).canvasGlowGradient,
                ),
                // Pages repaint on every transition and scroll; the boundary
                // keeps the gradients behind them from being repainted too.
                child: RepaintBoundary(
                  child: SafeArea(top: false, bottom: false, child: body),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
