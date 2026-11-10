/// Spacing, radius and motion scale for Stashly.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;

  static const double radiusMd = 12;
  static const double radiusLg = 20;
  static const double radiusXl = 28;

  static const double iconSm = 20;
  static const double iconLg = 48;
  static const double searchBarHeight = 52;
  static const double buttonHeight = 52;

  /// Widest a full-width primary button gets on large screens.
  static const double maxButtonWidth = 480;

  /// Keeps item photos from filling wide screens such as tablets or
  /// landscape phones.
  static const double photoMaxHeight = 220;

  /// Bottom list padding so the last row is not hidden by a floating button.
  static const double fabClearance = 88;

  /// Largest text scale the layouts are designed and tested for.
  static const double maxTextScale = 2;

  static const Duration press = Duration(milliseconds: 90);

  /// How far a tappable card shrinks while pressed.
  static const double pressedScale = 0.98;
  static const Duration fade = Duration(milliseconds: 180);
  static const Duration theme = Duration(milliseconds: 250);
}
