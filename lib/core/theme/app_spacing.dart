/// Spacing, radius and motion scale for Stashly.
abstract final class AppSpacing {
  /// Hairline gap, for example between a title and its caption.
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;

  static const double radiusMd = 14;

  /// Stat tiles and room buttons.
  static const double radiusTile = 16;

  /// Text and search fields.
  static const double radiusField = 18;
  static const double radiusLg = 20;
  static const double radiusXl = 26;

  static const double iconSm = 20;

  /// Line width of a small progress spinner inside a button.
  static const double spinnerStroke = 2;

  /// Rounded square behind a row or card icon.
  static const double iconTile = 40;

  /// Thumbnail or icon tile at the start of a list row.
  static const double rowLeading = 46;

  /// Smallest comfortable touch target.
  static const double touchTarget = 44;

  /// The floating navigation bar and its gap to the screen edges.
  static const double navHeight = 72;
  static const double navMargin = 16;
  static const double navCenterButton = 54;
  static const double iconLg = 48;
  static const double searchBarHeight = 54;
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

  /// A full page slide, e.g. Next and Back in the onboarding tour.
  static const Duration pageSlide = Duration(milliseconds: 420);

  /// Fade-through when switching tabs.
  static const Duration tabSwitch = Duration(milliseconds: 220);

  /// How far the incoming tab grows from while it fades in.
  static const double tabSwitchScale = 0.985;

  /// Scroll back to the top when the open tab is tapped again.
  static const Duration scrollToTop = Duration(milliseconds: 380);

  /// The whole animated splash, from still icon to faded out.
  static const Duration splash = Duration(milliseconds: 1900);

  /// With reduced motion: how long the finished splash stays, unmoving.
  static const Duration splashReducedHold = Duration(milliseconds: 800);

  /// After Back on Home, how long a second Back still closes the app.
  static const Duration exitConfirm = Duration(seconds: 2);
}
