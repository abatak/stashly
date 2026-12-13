import 'package:flutter/material.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import 'onboarding_motion.dart';

/// One segment per page that fills as the pager moves, so progress follows
/// the finger. Tapping a segment jumps to that page; screen readers get a
/// single progress value and use the Back and Next buttons instead.
class OnboardingProgress extends StatelessWidget {
  const OnboardingProgress({
    required this.controller,
    required this.pageCount,
    required this.onSelect,
    super.key,
  });

  final PageController controller;
  final int pageCount;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final page = onboardingPage(controller);
          final progress = ((page + 1) / pageCount).clamp(0.0, 1.0);
          final step = page.round().clamp(0, pageCount - 1) + 1;
          return Semantics(
            label: context.l10n.onboardingProgress(step, pageCount),
            value: '${(progress * 100).round()} percent',
            excludeSemantics: true,
            child: Row(
              children: [
                for (var index = 0; index < pageCount; index++) ...[
                  if (index > 0) const SizedBox(width: AppSpacing.xs + 2),
                  Expanded(
                    child: _Segment(
                      key: ValueKey('onboarding-step-$index'),
                      fill: (page + 1 - index).clamp(0.0, 1.0),
                      track: colors.line,
                      color: colors.primary,
                      onTap: () => onSelect(index),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.fill,
    required this.track,
    required this.color,
    required this.onTap,
    super.key,
  });

  /// 0 to 1.
  final double fill;
  final Color track;
  final Color color;
  final VoidCallback onTap;

  static const double _thickness = 4;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(_thickness);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      // A tall, invisible target around the thin bar.
      child: SizedBox(
        height: AppSpacing.touchTarget,
        child: Center(
          child: Container(
            height: _thickness,
            decoration: BoxDecoration(color: track, borderRadius: radius),
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: fill,
              child: DecoratedBox(
                decoration: BoxDecoration(color: color, borderRadius: radius),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
