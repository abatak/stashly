import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';

/// Dims the camera outside a rounded square and marks its corners, showing
/// where to hold the label.
class ScanFrame extends StatelessWidget {
  const ScanFrame({required this.color, required this.dimColor, super.key});

  final Color color;
  final Color dimColor;

  /// Share of the shorter side used by the frame.
  static const double _fraction = 0.68;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.infinite,
        painter: _ScanFramePainter(color: color, dimColor: dimColor),
      ),
    );
  }
}

class _ScanFramePainter extends CustomPainter {
  _ScanFramePainter({required this.color, required this.dimColor});

  final Color color;
  final Color dimColor;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide * ScanFrame._fraction;
    final frame = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: side,
        height: side,
      ),
      const Radius.circular(AppSpacing.radiusXl),
    );

    final dim = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(frame);
    canvas.drawPath(dim, Paint()..color = dimColor);

    // Corner brackets only, so the label itself stays unobstructed.
    final corner = side * 0.18;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final rect = frame.outerRect;
    const r = AppSpacing.radiusXl;
    for (final (x, y, dx, dy) in [
      (rect.left, rect.top, 1.0, 1.0),
      (rect.right, rect.top, -1.0, 1.0),
      (rect.left, rect.bottom, 1.0, -1.0),
      (rect.right, rect.bottom, -1.0, -1.0),
    ]) {
      final path = Path()
        ..moveTo(x, y + dy * corner)
        ..lineTo(x, y + dy * r)
        ..arcToPoint(
          Offset(x + dx * r, y),
          radius: const Radius.circular(r),
          clockwise: dx * dy > 0,
        )
        ..lineTo(x + dx * corner, y);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_ScanFramePainter old) =>
      old.color != color || old.dimColor != dimColor;
}
