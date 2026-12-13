import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/utils/app_accessibility.dart';
import '../core/extensions/app_l10n.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/services/data_changes.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_transition.dart';
import '../features/backup/data/datasources/backup_service.dart';
import '../features/items/data/repositories/item_photo_repository.dart';
import '../features/items/data/repositories/item_repository.dart';
import '../features/items/data/repositories/item_status_repository.dart';
import '../features/items/data/datasources/item_share.dart';
import '../features/items/data/datasources/photo_labeler.dart';
import '../features/items/data/datasources/photo_picker.dart';
import '../features/labels/data/datasources/label_printer.dart';
import '../features/labels/presentation/scanner/code_scanner.dart';
import '../features/locations/data/repositories/location_repository.dart';
import '../features/moving/data/repositories/move_repository.dart';
import '../features/onboarding/data/repositories/onboarding_repository.dart';
import '../features/onboarding/presentation/providers/onboarding_provider.dart';
import '../features/reminders/data/datasources/local_notification_service.dart';
import '../features/reminders/data/repositories/reminder_repository.dart';
import '../features/reminders/data/datasources/notification_service.dart';
import '../features/reminders/data/repositories/reminder_service.dart';
import '../features/settings/data/repositories/locale_settings_repository.dart';
import '../features/settings/data/repositories/theme_settings_repository.dart';
import '../features/settings/presentation/providers/locale_settings_provider.dart';
import '../features/settings/presentation/providers/theme_settings_provider.dart';
import '../features/startup/data/repositories/app_startup_repository.dart';
import '../features/startup/presentation/providers/app_startup_provider.dart';
import '../features/tags/data/repositories/tag_repository.dart';
import '../features/voice/data/datasources/speech_service.dart';
import '../features/search/data/repositories/recent_search_repository.dart';
import 'splash/splash_overlay.dart';
import 'router/app_router.dart';
import 'router/app_routes.dart';
import '../core/widgets/accessible_progress.dart';

class StashlyApp extends StatefulWidget {
  const StashlyApp({
    required this.startupRepository,
    required this.locationRepository,
    required this.itemRepository,
    required this.itemStatusRepository,
    required this.itemPhotoRepository,
    required this.photoPicker,
    required this.photoLabeler,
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
    required this.recentSearchRepository,
    required this.moveRepository,
    this.onReady,
    this.animatedSplash = false,
    super.key,
  });

  final AppStartupRepository startupRepository;
  final LocationRepository locationRepository;
  final ItemRepository itemRepository;
  final ItemStatusRepository itemStatusRepository;
  final ItemPhotoRepository itemPhotoRepository;
  final PhotoPicker photoPicker;
  final PhotoLabeler photoLabeler;
  final ReminderService reminderService;
  final ReminderRepository reminderRepository;
  final TagRepository tagRepository;
  final ItemShare itemShare;
  final NotificationService notificationService;
  final ThemeSettingsRepository themeSettingsRepository;
  final LocaleSettingsRepository localeSettingsRepository;
  final OnboardingRepository onboardingRepository;

  /// Called once, when the settings and onboarding state are loaded and
  /// the first real screen can be shown. Removes the native splash.
  final VoidCallback? onReady;

  /// Continues the native launch screen with [SplashOverlay], which
  /// animates the name and tagline in. Off in tests.
  final bool animatedSplash;
  final SpeechService speechService;
  final CodeScanner codeScanner;
  final LabelPrinter labelPrinter;
  final BackupService backupService;
  final RecentSearchRepository recentSearchRepository;
  final MoveRepository moveRepository;

  @override
  State<StashlyApp> createState() => _StashlyAppState();
}

class _StashlyAppState extends State<StashlyApp> {
  late final OnboardingProvider _onboarding;
  late final ThemeSettingsProvider _theme;
  late final LocaleSettingsProvider _locale;
  late final Listenable _loading;

  /// Turns true when [SplashOverlay] may start, right as the native
  /// launch screen goes away.
  final ValueNotifier<bool> _splashStart = ValueNotifier(false);
  late final GoRouter _router;
  StreamSubscription<String>? _openedReminders;

  @override
  void initState() {
    super.initState();
    _onboarding = OnboardingProvider(widget.onboardingRepository)..load();
    _theme = ThemeSettingsProvider(widget.themeSettingsRepository)..load();
    _locale = LocaleSettingsProvider(widget.localeSettingsRepository)..load();
    _loading = Listenable.merge([_onboarding, _theme, _locale])
      ..addListener(_checkReady);
    _router = createAppRouter(onboarding: _onboarding);
    _openedReminders = widget.notificationService.openedItemIds.listen(
      _openItem,
    );
    unawaited(widget.notificationService.takeLaunchItemId().then(_openItem));
  }

  /// The splash stays until the first screen is known and drawn in the
  /// saved theme and language, so nothing flashes in between.
  void _checkReady() {
    if (!_onboarding.isReady || !_theme.isLoaded || !_locale.isLoaded) return;
    _loading.removeListener(_checkReady);
    if (!widget.animatedSplash) {
      widget.onReady?.call();
      return;
    }
    // The overlay's first frame must already show the launch image, or the
    // icon would blink as the native screen hands over.
    // Above MaterialApp there is no MediaQuery; ask the platform directly,
    // as the launch screen does.
    final brightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    final logo = AssetImage(SplashOverlay.logoFor(brightness));
    unawaited(
      precacheImage(logo, context).whenComplete(() {
        if (!mounted) return;
        widget.onReady?.call();
        _splashStart.value = true;
      }),
    );
  }

  void _openItem(String? itemId) {
    if (itemId == null || !mounted) return;
    _router.push(AppRoutes.itemPath(itemId));
  }

  @override
  void dispose() {
    _openedReminders?.cancel();
    _loading.removeListener(_checkReady);
    _splashStart.dispose();
    _router.dispose();
    _onboarding.dispose();
    _theme.dispose();
    _locale.dispose();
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
        Provider<PhotoLabeler>.value(value: widget.photoLabeler),
        Provider<ReminderService>.value(value: widget.reminderService),
        Provider<ReminderRepository>.value(value: widget.reminderRepository),
        Provider<TagRepository>.value(value: widget.tagRepository),
        Provider<ItemShare>.value(value: widget.itemShare),
        Provider<SpeechService>.value(value: widget.speechService),
        Provider<CodeScanner>.value(value: widget.codeScanner),
        Provider<LabelPrinter>.value(value: widget.labelPrinter),
        Provider<BackupService>.value(value: widget.backupService),
        Provider<RecentSearchRepository>.value(
          value: widget.recentSearchRepository,
        ),
        Provider<MoveRepository>.value(value: widget.moveRepository),
        ChangeNotifierProvider(
          create: (_) =>
              AppStartupProvider(widget.startupRepository)..initialize(),
        ),
        ChangeNotifierProvider<ThemeSettingsProvider>.value(value: _theme),
        ChangeNotifierProvider<LocaleSettingsProvider>.value(value: _locale),
        ChangeNotifierProvider<OnboardingProvider>.value(value: _onboarding),
        ChangeNotifierProvider(create: (_) => DataChanges()),
      ],
      child: _ThemedApp(
        router: _router,
        reminderService: widget.reminderService,
        notificationService: widget.notificationService,
        splashStart: widget.animatedSplash ? _splashStart : null,
      ),
    );
  }
}

class _ThemedApp extends StatelessWidget {
  const _ThemedApp({
    required this.router,
    required this.reminderService,
    required this.notificationService,
    this.splashStart,
  });

  final GoRouter router;
  final ReminderService reminderService;
  final NotificationService notificationService;

  /// Set when the animated splash is shown over the app.
  final ValueListenable<bool>? splashStart;

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select((ThemeSettingsProvider p) => p.themeMode);
    final locale = context.select((LocaleSettingsProvider p) => p.locale);
    final onboardingReady = context.select((OnboardingProvider p) => p.isReady);

    return ThemeTransition(
      builder: (context, revealing) => MaterialApp.router(
        title: 'Stashly',
        debugShowCheckedModeBanner: false,
        scrollBehavior: const _AppScrollBehavior(),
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
          if (splashStart case final start?) {
            body = SplashOverlay(start: start, child: body);
          }
          // Large text stays supported up to 2x; beyond that layouts would
          // only show a few words per line. Side insets keep content clear of
          // the notch in landscape.
          return MediaQuery.withClampedTextScaling(
            maxScaleFactor: AppSpacing.maxTextScale,
            child: ColoredBox(
              color: AppColors.of(context).background,
              child: SafeArea(top: false, bottom: false, child: body),
            ),
          );
        },
      ),
    );
  }
}

/// Scrolling for the whole app: platform physics as usual, and dragging a
/// list closes the keyboard, so results under it can be reached.
class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  ScrollViewKeyboardDismissBehavior getKeyboardDismissBehavior(
    BuildContext context,
  ) => ScrollViewKeyboardDismissBehavior.onDrag;
}
