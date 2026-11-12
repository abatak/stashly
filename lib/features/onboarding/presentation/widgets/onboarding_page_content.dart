import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../onboarding_slides.dart';
import 'onboarding_illustration.dart';
import 'onboarding_motion.dart';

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
    final illustration = OnboardingIllustration(
      scene: slide.scene,
      semanticLabel: slide.imageLabel,
      tone: slide.tone,
      controller: controller,
      index: index,
    );
    final copy = _ParallaxCopy(
      controller: controller,
      index: index,
      child: _SlideText(slide: slide),
    );

    return Padding(
      // The pager is full width; the page keeps clear of the screen edges.
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md + AppSpacing.sm,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Wide and short (landscape phones): picture beside the text so
          // neither has to shrink to a sliver.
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
  }
}

/// The text trails the page a little and fades, so it reads as a layer
/// behind the picture. Built once; only moved while swiping.
class _ParallaxCopy extends StatelessWidget {
  const _ParallaxCopy({
    required this.controller,
    required this.index,
    required this.child,
  });

  final PageController controller;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, child) {
        final offset = onboardingOffset(controller, index);
        final opacity = (1 - offset.abs() * 0.85).clamp(0.0, 1.0);
        if (reduceMotion) return Opacity(opacity: opacity, child: child);
        return Opacity(
          opacity: opacity,
          child: FractionalTranslation(
            translation: Offset(offset * 0.3, 0),
            child: child,
          ),
        );
      },
    );
  }
}

class _SlideText extends StatelessWidget {
  const _SlideText({required this.slide});

  final OnboardingSlide slide;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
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
    );
  }
}
