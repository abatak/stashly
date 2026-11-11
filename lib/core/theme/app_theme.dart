import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

/// Central [ThemeData] for Stashly. Widgets should read colors and type
/// from the theme rather than branching on light or dark mode.
abstract final class AppTheme {
  static ThemeData get light => _cached(Brightness.light);

  static ThemeData get dark => _cached(Brightness.dark);

  /// Building a theme is not free and the app asks for both on every
  /// rebuild of its root, so each is built once per platform.
  static final Map<(Brightness, TargetPlatform), ThemeData> _cache = {};

  static ThemeData _cached(Brightness brightness) =>
      _cache[(brightness, defaultTargetPlatform)] ??= _theme(
        brightness == Brightness.light ? AppColors.light : AppColors.dark,
        brightness,
      );

  static ThemeData _theme(AppColors colors, Brightness brightness) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      secondary: colors.secondary,
      onSecondary: colors.onSecondary,
      surface: colors.surface,
      onSurface: colors.textPrimary,
      onSurfaceVariant: colors.textSecondary,
      error: colors.error,
      onError: colors.onError,
      outline: colors.divider,
      outlineVariant: colors.glassBorder,
    );

    // San Francisco on iOS, Roboto on Android.
    final platform = defaultTargetPlatform;
    final isCupertino =
        platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
    final typography = Typography.material2021(platform: platform);
    final baseText = brightness == Brightness.light
        ? typography.black
        : typography.white;

    final textTheme = _refine(
      baseText,
      cupertino: isCupertino,
    ).apply(bodyColor: colors.textPrimary, displayColor: colors.textPrimary);

    final radius = BorderRadius.circular(AppSpacing.radiusLg);
    final controlShape = RoundedRectangleBorder(borderRadius: radius);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      platform: platform,
      colorScheme: colorScheme,
      extensions: [colors],
      // iOS: native slide with swipe-back and a highlight instead of a ripple.
      // Android: predictive back.
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      splashFactory: isCupertino ? NoSplash.splashFactory : null,
      highlightColor: isCupertino
          ? colors.primary.withValues(alpha: 0.10)
          : null,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: colors.background,
      dividerColor: colors.divider,
      textTheme: textTheme,
      iconTheme: IconThemeData(color: colors.textSecondary),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: isCupertino,
        titleTextStyle: textTheme.titleLarge,
        // The bar is transparent, so Flutter can't infer the status bar
        // icon colour from it: dark icons on the light canvas and vice versa.
        systemOverlayStyle:
            (brightness == Brightness.light
                    ? SystemUiOverlayStyle.dark
                    : SystemUiOverlayStyle.light)
                .copyWith(statusBarColor: Colors.transparent),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colors.textSecondary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        minVerticalPadding: AppSpacing.sm,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(88, 44),
          shape: controlShape,
          textStyle: textTheme.titleSmall,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          foregroundColor: colors.textPrimary,
          side: BorderSide(color: colors.glassBorder),
          shape: controlShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        elevation: 2,
        highlightElevation: 3,
        shape: controlShape,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.glassFill,
        hintStyle: textTheme.bodyLarge?.copyWith(color: colors.textSecondary),
        labelStyle: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: colors.glassBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: colors.glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: colors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: colors.error, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.surface,
        contentTextStyle: textTheme.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSpacing.radiusXl),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
      ),
      dividerTheme: DividerThemeData(color: colors.divider, space: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.primary),
      // The glass fill and top edge come from AppNavigationBar.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: colors.primary.withValues(alpha: 0.16),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? colors.primary
                : colors.textSecondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelMedium?.copyWith(
            color: states.contains(WidgetState.selected)
                ? colors.primary
                : colors.textSecondary,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : null,
          ),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        scrimColor: colors.scrim,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadiusDirectional.horizontal(
            end: Radius.circular(AppSpacing.radiusXl),
          ),
        ),
      ),
    );
  }

  /// Slightly heavier titles and tighter large type for a calmer hierarchy.
  ///
  /// On iOS the Material letter spacing (tuned for Roboto) makes San
  /// Francisco look loose, so it is reset to the system default.
  static TextTheme _refine(TextTheme textTheme, {required bool cupertino}) {
    const normal = TextStyle(letterSpacing: 0);
    final base = cupertino
        ? textTheme.merge(
            const TextTheme(
              displayLarge: normal,
              displayMedium: normal,
              displaySmall: normal,
              headlineLarge: normal,
              headlineMedium: normal,
              headlineSmall: normal,
              titleLarge: normal,
              titleMedium: normal,
              titleSmall: normal,
              bodyLarge: normal,
              bodyMedium: normal,
              bodySmall: normal,
              labelLarge: normal,
              labelMedium: normal,
              labelSmall: normal,
            ),
          )
        : textTheme;
    return base.copyWith(
      headlineMedium: base.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      headlineSmall: base.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleLarge: base.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      ),
      titleMedium: base.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: base.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: base.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      bodyLarge: base.bodyLarge?.copyWith(height: 1.4),
      bodyMedium: base.bodyMedium?.copyWith(height: 1.4),
    );
  }
}
