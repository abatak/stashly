import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../onboarding_slides.dart';
import 'onboarding_illustration.dart';

/// Illustration, title, and description for a single onboarding page.
class OnboardingPageContent extends StatelessWidget {
  const OnboardingPageContent({
    required this.slide,
    required this.index,
    required this.controller,
    super.key,
  });

  final OnboardingSlide slide;
  final int index;
  final PageController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final page = controller.hasClients
            ? (controller.page ?? controller.initialPage.toDouble())
            : 0.0;
        final focus = (1.0 - (page - index).abs()).clamp(0.0, 1.0);
        final reduceMotion = MediaQuery.disableAnimationsOf(context);
        final colors = AppColors.of(context);
        final textTheme = Theme.of(context).textTheme;
        final slideY = reduceMotion ? 0.0 : 0.06 * (1 - focus);
        final textOpacity = reduceMotion ? 1.0 : (0.45 + (0.55 * focus));

        final illustration = OnboardingIllustration(
          assetPath: slide.assetPath,
          semanticLabel: slide.imageLabel,
          focus: focus,
          offset: (page - index).clamp(-1.0, 1.0),
        );
        final copy = Opacity(
          opacity: textOpacity,
          child: Transform.translate(
            offset: Offset(0, 12 * slideY),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      slide.title,
                      style: textTheme.headlineMedium?.copyWith(
                        color: colors.textPrimary,
                        height: 1.15,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    slide.description,
                    style: textTheme.bodyLarge?.copyWith(
                      color: colors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Wide and short (landscape phones): picture beside the text
              // so neither has to shrink to a sliver.
              if (constraints.maxWidth > constraints.maxHeight * 1.4) {
                return Row(
                  children: [
                    Expanded(child: illustration),
                    const SizedBox(width: AppSpacing.xl),
                    Expanded(child: Center(child: copy)),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 3, child: illustration),
                  const SizedBox(height: AppSpacing.xl),
                  Flexible(flex: 2, child: copy),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
