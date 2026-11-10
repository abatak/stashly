import 'package:flutter/material.dart';

import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';

/// Thin linear tour progress, driven by a [PageController] during swipes.
class OnboardingProgress extends StatelessWidget {
  const OnboardingProgress({
    required this.controller,
    required this.pageCount,
    super.key,
  });

  final PageController controller;
  final int pageCount;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final page = controller.hasClients
            ? (controller.page ?? controller.initialPage.toDouble())
            : 0.0;
        final progress = ((page + 1) / pageCount).clamp(0.0, 1.0);
        final step = page.round().clamp(0, pageCount - 1) + 1;
        final colors = AppColors.of(context);

        return Semantics(
          label: context.l10n.onboardingProgress(step, pageCount),
          value: '${(progress * 100).round()} percent',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: colors.divider,
              color: colors.primary,
            ),
          ),
        );
      },
    );
  }
}
