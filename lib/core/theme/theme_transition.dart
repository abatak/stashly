import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Builds the app; [revealing] is true while a theme reveal is running, so
/// the app can switch themes instantly underneath it.
typedef ThemeTransitionBuilder = Widget Function(
  BuildContext context,
  bool revealing,
);

/// Circular reveal between light and dark themes.
///
/// Wraps the whole app. [ThemeTransitionState.run] takes a snapshot of the
/// current screen, applies the change, then uncovers the new theme in a
/// circle growing from where the user tapped.
class ThemeTransition extends StatefulWidget {
  const ThemeTransition({required this.builder, super.key});

  final ThemeTransitionBuilder builder;

  static const Duration duration = Duration(milliseconds: 650);

  /// The nearest transition, or null outside the app (for example in
  /// isolated widget tests).
  static ThemeTransitionState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<ThemeTransitionState>();

  @override
  State<ThemeTransition> createState() => ThemeTransitionState();
}

class ThemeTransitionState extends State<ThemeTransition>
    with SingleTickerProviderStateMixin {
  final GlobalKey _boundaryKey = GlobalKey();
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: ThemeTransition.duration,
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutCubic,
  );

  ui.Image? _snapshot;
  Offset _origin = Offset.zero;

  bool get _revealing => _snapshot != null;

  /// Applies [change] with a reveal from [origin] (global coordinates).
  /// Without animations (reduced motion) the change is applied directly.
  Future<void> run({
    required Offset origin,
    required VoidCallback change,
  }) async {
    final boundary =
        _boundaryKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    // This widget sits above MaterialApp, so read the view directly.
    final view = View.of(context);
    final reduceMotion =
        view.platformDispatcher.accessibilityFeatures.disableAnimations;
    if (reduceMotion || boundary == null || _revealing) {
      change();
      return;
    }

    final snapshot = boundary.toImageSync(pixelRatio: view.devicePixelRatio);
    final local = boundary.globalToLocal(origin);
    setState(() {
      _snapshot = snapshot;
      _origin = local;
    });
    change();
    try {
      await _controller.forward(from: 0).orCancel;
    } on TickerCanceled {
      // Disposed mid-reveal; nothing left to clean up on screen.
    } finally {
      if (mounted) setState(() => _snapshot = null);
      snapshot.dispose();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        RepaintBoundary(
          key: _boundaryKey,
          child: widget.builder(context, _revealing),
        ),
        if (snapshot != null)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _progress,
                builder: (context, _) => CustomPaint(
                  painter: _RevealPainter(
                    snapshot: snapshot,
                    origin: _origin,
                    progress: _progress.value,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Paints the old screen everywhere except inside the growing circle.
class _RevealPainter extends CustomPainter {
  _RevealPainter({
    required this.snapshot,
    required this.origin,
    required this.progress,
  });

  final ui.Image snapshot;
  final Offset origin;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    // Far enough to cover the corner furthest from the tap.
    final maxRadius = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ].map((corner) => (corner - origin).distance).reduce(math.max);

    final hole = Path()
      ..addOval(Rect.fromCircle(center: origin, radius: maxRadius * progress));
    final visible = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      hole,
    );
    canvas
      ..save()
      ..clipPath(visible);
    paintImage(
      canvas: canvas,
      rect: Offset.zero & size,
      image: snapshot,
      fit: BoxFit.fill,
      filterQuality: FilterQuality.medium,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RevealPainter old) =>
      old.progress != progress || old.snapshot != snapshot;
}
