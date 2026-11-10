import 'package:flutter/material.dart';

/// Semantic colors for the current theme. Widgets should read these through
/// [AppColors.of] or [ThemeData.colorScheme], never by checking light/dark.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.onPrimary,
    required this.secondary,
    required this.onSecondary,
    required this.background,
    required this.surface,
    required this.textPrimary,
    required this.textSecondary,
    required this.error,
    required this.onError,
    required this.success,
    required this.warning,
    required this.divider,
    required this.scrim,
    required this.glassFill,
    required this.glassBorder,
    required this.gradientBegin,
    required this.gradientEnd,
    required this.shadowColor,
    required this.canvasGlow,
  });

  static AppColors of(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>();
    assert(colors != null, 'AppColors is missing from ThemeData.extensions.');
    return colors!;
  }

  final Color primary;
  final Color onPrimary;
  final Color secondary;
  final Color onSecondary;
  final Color background;
  final Color surface;
  final Color textPrimary;
  final Color textSecondary;
  final Color error;
  final Color onError;
  final Color success;
  final Color warning;
  final Color divider;
  final Color scrim;
  final Color glassFill;
  final Color glassBorder;
  final Color gradientBegin;
  final Color gradientEnd;
  final Color shadowColor;

  /// Soft accent light in the top corner of the canvas.
  final Color canvasGlow;

  LinearGradient get canvasGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gradientBegin, gradientEnd],
  );

  /// Accent glow layered over [canvasGradient]; it fades out well before
  /// the content area so text contrast is unaffected.
  RadialGradient get canvasGlowGradient => RadialGradient(
    center: const Alignment(0.9, -1.05),
    radius: 1.1,
    colors: [canvasGlow, canvasGlow.withValues(alpha: 0)],
  );

  List<BoxShadow> get glassShadow => [
    BoxShadow(color: shadowColor, blurRadius: 20, offset: const Offset(0, 8)),
  ];

  /// Airy morning light: cool off-white canvas, deep teal accent (AA on
  /// white), bright white glass with a fine edge.
  static const light = AppColors(
    primary: Color(0xFF0E7483),
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFF566373),
    onSecondary: Color(0xFFFFFFFF),
    background: Color(0xFFF3F6F9),
    surface: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF0F1B26),
    textSecondary: Color(0xFF566373),
    error: Color(0xFFB42318),
    onError: Color(0xFFFFFFFF),
    success: Color(0xFF2B7A46),
    warning: Color(0xFFA3540A),
    divider: Color(0xFFD9E1E8),
    scrim: Color(0x52000000),
    glassFill: Color(0xEBFFFFFF),
    glassBorder: Color(0x140F1B26),
    gradientBegin: Color(0xFFF8FAFC),
    gradientEnd: Color(0xFFE5EDF2),
    shadowColor: Color(0x120C1A27),
    canvasGlow: Color(0x2E3CC7D6),
  );

  /// Calm midnight: deep blue-black canvas, luminous teal accent, smoky
  /// translucent glass.
  static const dark = AppColors(
    primary: Color(0xFF52D4E3),
    onPrimary: Color(0xFF04232A),
    secondary: Color(0xFF97A5B4),
    onSecondary: Color(0xFF0A1016),
    background: Color(0xFF0A1016),
    surface: Color(0xFF151E28),
    textPrimary: Color(0xFFEDF2F7),
    textSecondary: Color(0xFF97A5B4),
    error: Color(0xFFFF8A80),
    onError: Color(0xFF3B0A0A),
    success: Color(0xFF7DCEA0),
    warning: Color(0xFFFFC46B),
    divider: Color(0xFF24303D),
    scrim: Color(0x80000000),
    glassFill: Color(0x17FFFFFF),
    glassBorder: Color(0x1FFFFFFF),
    gradientBegin: Color(0xFF111B26),
    gradientEnd: Color(0xFF070B10),
    shadowColor: Color(0x73000000),
    canvasGlow: Color(0x2952D4E3),
  );

  @override
  AppColors copyWith({
    Color? primary,
    Color? onPrimary,
    Color? secondary,
    Color? onSecondary,
    Color? background,
    Color? surface,
    Color? textPrimary,
    Color? textSecondary,
    Color? error,
    Color? onError,
    Color? success,
    Color? warning,
    Color? divider,
    Color? scrim,
    Color? glassFill,
    Color? glassBorder,
    Color? gradientBegin,
    Color? gradientEnd,
    Color? shadowColor,
    Color? canvasGlow,
  }) {
    return AppColors(
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      secondary: secondary ?? this.secondary,
      onSecondary: onSecondary ?? this.onSecondary,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      divider: divider ?? this.divider,
      scrim: scrim ?? this.scrim,
      glassFill: glassFill ?? this.glassFill,
      glassBorder: glassBorder ?? this.glassBorder,
      gradientBegin: gradientBegin ?? this.gradientBegin,
      gradientEnd: gradientEnd ?? this.gradientEnd,
      shadowColor: shadowColor ?? this.shadowColor,
      canvasGlow: canvasGlow ?? this.canvasGlow,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      onSecondary: Color.lerp(onSecondary, other.onSecondary, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      error: Color.lerp(error, other.error, t)!,
      onError: Color.lerp(onError, other.onError, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      gradientBegin: Color.lerp(gradientBegin, other.gradientBegin, t)!,
      gradientEnd: Color.lerp(gradientEnd, other.gradientEnd, t)!,
      shadowColor: Color.lerp(shadowColor, other.shadowColor, t)!,
      canvasGlow: Color.lerp(canvasGlow, other.canvasGlow, t)!,
    );
  }
}
