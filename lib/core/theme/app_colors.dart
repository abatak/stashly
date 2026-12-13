import 'package:flutter/material.dart';

/// Semantic colors for the current theme. Widgets should read these through
/// [AppColors.of] or [ThemeData.colorScheme], never by checking light/dark.
///
/// Every accent has a soft tint for the rounded icon tiles behind it.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.background,
    required this.surface,
    required this.raised,
    required this.line,
    required this.textPrimary,
    required this.textSecondary,
    required this.error,
    required this.onError,
    required this.errorSoft,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.violet,
    required this.violetSoft,
    required this.scrim,
    required this.navFill,
    required this.cardShadowColor,
    required this.cardHighlight,
    required this.navShadowColor,
    required this.fabShadowColor,
  });

  static AppColors of(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>();
    assert(colors != null, 'AppColors is missing from ThemeData.extensions.');
    return colors!;
  }

  /// Teal accent: the main action, the selected tab, links.
  final Color primary;
  final Color onPrimary;
  final Color primarySoft;

  /// The page behind everything.
  final Color background;

  /// Cards, sheets, fields.
  final Color surface;

  /// A step above [surface]: icon tiles and thumbnails inside cards.
  final Color raised;

  /// Card edges and dividers.
  final Color line;
  final Color textPrimary;
  final Color textSecondary;

  /// Errors and missing items (coral).
  final Color error;
  final Color onError;
  final Color errorSoft;
  final Color success;
  final Color successSoft;

  /// Lent items (amber).
  final Color warning;
  final Color warningSoft;

  /// A fourth accent for room tiles.
  final Color violet;
  final Color violetSoft;
  final Color scrim;

  /// The floating navigation bar.
  final Color navFill;
  final Color cardShadowColor;

  /// A 1px light edge along the top of cards. Dark cards have no shadow to
  /// lift them, so this separates them from the page; clear in light mode.
  final Color cardHighlight;
  final Color navShadowColor;
  final Color fabShadowColor;

  /// A hairline lift for cards in light mode; in dark mode a light top
  /// edge instead, since shadows don't show on a dark page.
  List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: cardShadowColor,
      blurRadius: 2,
      offset: const Offset(0, 1),
    ),
    BoxShadow(color: cardHighlight, offset: const Offset(0, -1)),
  ];

  List<BoxShadow> get navShadow => [
    BoxShadow(
      color: navShadowColor,
      blurRadius: 30,
      offset: const Offset(0, 10),
    ),
  ];

  List<BoxShadow> get fabShadow => [
    BoxShadow(
      color: fabShadowColor,
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  /// Cool off-white page, white cards, deep teal accent (AA on white).
  static const light = AppColors(
    primary: Color(0xFF087680),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFDDF1F2),
    background: Color(0xFFF3F6F6),
    surface: Color(0xFFFFFFFF),
    raised: Color(0xFFEAF0F1),
    line: Color(0xFFDCE5E7),
    textPrimary: Color(0xFF0E1A1C),
    textSecondary: Color(0xFF55676C),
    error: Color(0xFFB23A2C),
    onError: Color(0xFFFFFFFF),
    errorSoft: Color(0xFFFBE4E0),
    success: Color(0xFF1D7546),
    successSoft: Color(0xFFDDF2E5),
    warning: Color(0xFF8F5208),
    warningSoft: Color(0xFFFBEFD9),
    violet: Color(0xFF5B48C2),
    violetSoft: Color(0xFFECE8FD),
    scrim: Color(0x52000000),
    navFill: Color(0xF5FFFFFF),
    cardShadowColor: Color(0x0D0E1A1C),
    cardHighlight: Color(0x00FFFFFF),
    navShadowColor: Color(0x1F0E1A1C),
    fabShadowColor: Color(0x4D087680),
  );

  /// Deep green-black page, cards a clear step lighter, luminous teal accent.
  static const dark = AppColors(
    primary: Color(0xFF5ED3DB),
    onPrimary: Color(0xFF05292C),
    primarySoft: Color(0x245ED3DB),
    background: Color(0xFF0D1416),
    surface: Color(0xFF172125),
    raised: Color(0xFF212E33),
    line: Color(0xFF2B3A40),
    textPrimary: Color(0xFFEAF1F2),
    textSecondary: Color(0xFF97A8AD),
    error: Color(0xFFFF8E7E),
    onError: Color(0xFF3B0A0A),
    errorSoft: Color(0x26FF8E7E),
    success: Color(0xFF72D49B),
    successSoft: Color(0x2672D49B),
    warning: Color(0xFFF2B85B),
    warningSoft: Color(0x26F2B85B),
    violet: Color(0xFFB4A7FF),
    violetSoft: Color(0x26B4A7FF),
    scrim: Color(0x80000000),
    navFill: Color(0xF0172125),
    cardShadowColor: Color(0x00000000),
    cardHighlight: Color(0x14FFFFFF),
    navShadowColor: Color(0x73000000),
    fabShadowColor: Color(0x475ED3DB),
  );

  @override
  AppColors copyWith({
    Color? primary,
    Color? onPrimary,
    Color? primarySoft,
    Color? background,
    Color? surface,
    Color? raised,
    Color? line,
    Color? textPrimary,
    Color? textSecondary,
    Color? error,
    Color? onError,
    Color? errorSoft,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? violet,
    Color? violetSoft,
    Color? scrim,
    Color? navFill,
    Color? cardShadowColor,
    Color? cardHighlight,
    Color? navShadowColor,
    Color? fabShadowColor,
  }) {
    return AppColors(
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primarySoft: primarySoft ?? this.primarySoft,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      raised: raised ?? this.raised,
      line: line ?? this.line,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      errorSoft: errorSoft ?? this.errorSoft,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      violet: violet ?? this.violet,
      violetSoft: violetSoft ?? this.violetSoft,
      scrim: scrim ?? this.scrim,
      navFill: navFill ?? this.navFill,
      cardShadowColor: cardShadowColor ?? this.cardShadowColor,
      cardHighlight: cardHighlight ?? this.cardHighlight,
      navShadowColor: navShadowColor ?? this.navShadowColor,
      fabShadowColor: fabShadowColor ?? this.fabShadowColor,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      primary: mix(primary, other.primary),
      onPrimary: mix(onPrimary, other.onPrimary),
      primarySoft: mix(primarySoft, other.primarySoft),
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      raised: mix(raised, other.raised),
      line: mix(line, other.line),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      error: mix(error, other.error),
      onError: mix(onError, other.onError),
      errorSoft: mix(errorSoft, other.errorSoft),
      success: mix(success, other.success),
      successSoft: mix(successSoft, other.successSoft),
      warning: mix(warning, other.warning),
      warningSoft: mix(warningSoft, other.warningSoft),
      violet: mix(violet, other.violet),
      violetSoft: mix(violetSoft, other.violetSoft),
      scrim: mix(scrim, other.scrim),
      navFill: mix(navFill, other.navFill),
      cardShadowColor: mix(cardShadowColor, other.cardShadowColor),
      cardHighlight: mix(cardHighlight, other.cardHighlight),
      navShadowColor: mix(navShadowColor, other.navShadowColor),
      fabShadowColor: mix(fabShadowColor, other.fabShadowColor),
    );
  }
}
