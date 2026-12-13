import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/extensions/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';

/// Continues the native launch screen and animates the brand in.
///
/// The first frame draws the launch screen's own image at the same size
/// and place, in the colours of the phone's light or dark mode as the
/// launch screen does, so the hand-off is invisible. When [start] turns
/// true the icon glides up, the name and translated tagline come in below
/// it, and the whole screen fades into [child]. [child] is built
/// underneath the whole time and keeps its state.
class SplashOverlay extends StatefulWidget {
  const SplashOverlay({required this.start, required this.child, super.key});

  final ValueListenable<bool> start;
  final Widget child;

  /// The launch screen image: a [logoSize] square holding the
  /// [tileSize] icon tile. Drawn by tool/generate_splash.py.
  static String logoFor(Brightness brightness) => brightness == Brightness.dark
      ? 'assets/splash/splash_logo_dark.png'
      : 'assets/splash/splash_logo.png';

  static const double logoSize = 240;
  static const double tileSize = 168;

  @override
  State<SplashOverlay> createState() => _SplashOverlayState();
}

class _SplashOverlayState extends State<SplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _Timing.total,
  );
  final ValueNotifier<bool> _visible = ValueNotifier(true);

  @override
  void initState() {
    super.initState();
    widget.start.addListener(_maybeStart);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeStart());
  }

  @override
  void dispose() {
    widget.start.removeListener(_maybeStart);
    _controller.dispose();
    _visible.dispose();
    super.dispose();
  }

  Future<void> _maybeStart() async {
    if (!mounted || !widget.start.value || _controller.isAnimating) return;
    if (_controller.value > 0) return;
    widget.start.removeListener(_maybeStart);
    if (MediaQuery.disableAnimationsOf(context)) {
      // Everything in place at once, a short look, then straight in.
      _controller.value = _Timing.arrived;
      await _controller.animateTo(
        _Timing.leaving,
        duration: _Timing.reducedHold,
      );
    } else {
      await _controller.forward();
    }
    if (mounted) _visible.value = false;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        ValueListenableBuilder<bool>(
          valueListenable: _visible,
          builder: (context, visible, splash) =>
              visible ? splash! : const SizedBox.shrink(),
          child: Positioned.fill(
            child: AbsorbPointer(
              child: ExcludeSemantics(
                // Above the app's pages: give the text plain defaults
                // instead of the debug underline of unstyled text.
                child: Material(
                  type: MaterialType.transparency,
                  child: _SplashScene(animation: _controller),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The sequence, as shares of [total]: everything arrives by [arrived],
/// holds, and fades out from [leaving].
abstract final class _Timing {
  static const Duration total = AppSpacing.splash;
  static const double still = 0.10;
  static const double arrived = 0.72;
  static const double leaving = 0.84;

  /// With reduced motion: how long the finished splash stays, unmoving.
  static const Duration reducedHold = AppSpacing.splashReducedHold;
}

class _SplashScene extends StatelessWidget {
  const _SplashScene({required this.animation});

  final Animation<double> animation;

  /// How far the icon rises, so icon and words end up centred together.
  static const double _lift = 60;

  /// From the bottom of the tile to the top of the name.
  static const double _wordsGap = 28;

  Animation<double> _part(double begin, double end, Curve curve) =>
      CurvedAnimation(
        parent: animation,
        curve: Interval(begin, end, curve: curve),
      );

  @override
  Widget build(BuildContext context) {
    final brightness = MediaQuery.platformBrightnessOf(context);
    final colors = brightness == Brightness.dark
        ? AppColors.dark
        : AppColors.light;
    final screen = MediaQuery.sizeOf(context);
    // Nothing moves for the first [_Timing.still]: iOS fades its launch
    // view out over the first frames, and a moving icon would ghost.
    final rise = _part(_Timing.still, 0.40, Curves.easeOutCubic);
    final leave = _part(_Timing.leaving, 1, Curves.easeIn);
    // The words may be wider than the logo, but stay on screen.
    final overhang =
        (screen.width - SplashOverlay.logoSize) / 2 - AppSpacing.lg;
    final logoMargin = (SplashOverlay.logoSize - SplashOverlay.tileSize) / 2;

    return AnimatedBuilder(
      animation: leave,
      builder: (context, scene) => Opacity(
        opacity: 1 - leave.value,
        child: Transform.scale(scale: 1 + 0.04 * leave.value, child: scene),
      ),
      child: ColoredBox(
        color: colors.background,
        child: Center(
          child: AnimatedBuilder(
            animation: rise,
            builder: (context, logo) => Transform.translate(
              offset: Offset(0, -_lift * rise.value),
              child: logo,
            ),
            child: SizedBox.square(
              dimension: SplashOverlay.logoSize,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      SplashOverlay.logoFor(brightness),
                      gaplessPlayback: true,
                    ),
                  ),
                  Positioned(
                    top: SplashOverlay.logoSize - logoMargin + _wordsGap,
                    left: -overhang,
                    right: -overhang,
                    child: _Words(
                      colors: colors,
                      title: _part(0.20, 0.46, Curves.easeOutCubic),
                      rule: _part(0.36, 0.52, Curves.easeOutCubic),
                      first: _part(0.42, 0.64, Curves.easeOutCubic),
                      second: _part(0.50, _Timing.arrived, Curves.easeOutCubic),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The name, a short accent rule, and the two tagline lines in small,
/// widely spaced capitals.
class _Words extends StatelessWidget {
  const _Words({
    required this.colors,
    required this.title,
    required this.rule,
    required this.first,
    required this.second,
  });

  final AppColors colors;
  final Animation<double> title;
  final Animation<double> rule;
  final Animation<double> first;
  final Animation<double> second;

  // The wordmark is a logo, so its sizes are its own rather than the
  // text theme's.
  static const double _nameSize = 42;
  static const double _taglineSize = 11.5;

  /// The short bar between the name and the tagline, fully drawn.
  static const double _ruleWidth = 22;
  static const double _ruleHeight = 3;
  static const double _ruleRadius = 2;

  /// The tagline's final letter spacing; it starts wider and draws in.
  static const double _tracking = 3.2;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const display = TextStyle(fontFamily: AppTheme.displayFont);
    final tagline = display.copyWith(
      fontSize: _taglineSize,
      fontWeight: FontWeight.w700,
      height: 1.3,
    );
    // Large text is honoured a little; the words are a logo, not reading.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Rise(
              animation: title,
              distance: 10,
              child: Text(
                'Stashly',
                style: display.copyWith(
                  fontSize: _nameSize,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                  letterSpacing: -0.5,
                  color: colors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm + 4),
            AnimatedBuilder(
              animation: rule,
              builder: (context, _) => Container(
                width: _ruleWidth * rule.value,
                height: _ruleHeight,
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(_ruleRadius),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm + 4),
            _TrackingIn(
              animation: first,
              text: l10n.splashTaglineStash.toUpperCase(),
              style: tagline.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xs + AppSpacing.xxs),
            _TrackingIn(
              animation: second,
              text: l10n.splashTaglineFind.toUpperCase(),
              style: tagline.copyWith(color: colors.primary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fades in while rising a little into place.
class _Rise extends StatelessWidget {
  const _Rise({
    required this.animation,
    required this.distance,
    required this.child,
  });

  final Animation<double> animation;
  final double distance;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) => Opacity(
        opacity: animation.value,
        child: Transform.translate(
          offset: Offset(0, distance * (1 - animation.value)),
          child: child,
        ),
      ),
    );
  }
}

/// A tagline line that fades in while its letters draw closer together.
class _TrackingIn extends StatelessWidget {
  const _TrackingIn({
    required this.animation,
    required this.text,
    required this.style,
  });

  final Animation<double> animation;
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) => Opacity(
        opacity: animation.value,
        child: Text(
          text,
          maxLines: 1,
          textAlign: TextAlign.center,
          style: style.copyWith(
            letterSpacing: _Words._tracking * (2 - animation.value),
          ),
        ),
      ),
    );
  }
}
