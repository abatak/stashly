import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import 'onboarding_scenes.dart';

/// Onboarding artwork: a rounded 4:3 card holding a small scene built from
/// the app's own pieces, with a soft accent glow and a gentle parallax
/// while swiping.
///
/// [offset] is how far this page is from the centre (-1 to 1); [focus] is
/// 1 when the page is fully on screen.
class OnboardingIllustration extends StatelessWidget {
  const OnboardingIllustration({
    required this.scene,
    required this.semanticLabel,
    this.focus = 1,
    this.offset = 0,
    super.key,
  });

  final OnboardingScene scene;
  final String semanticLabel;
  final double focus;
  final double offset;

  static const double _aspectRatio = 4 / 3;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final scale = reduceMotion ? 1.0 : 0.94 + (0.06 * focus);
    final radius = BorderRadius.circular(AppSpacing.radiusXl);

    return LayoutBuilder(
      builder: (context, constraints) {
        // The largest 4:3 frame that fits, so the scene is never cropped
        // by the layout.
        final width = constraints.maxWidth
            .clamp(0.0, constraints.maxHeight * _aspectRatio)
            .toDouble();
        final height = width / _aspectRatio;
        final shift = reduceMotion ? 0.0 : -offset * width * 0.06;

        return Center(
          child: Transform.scale(
            scale: scale,
            child: Semantics(
              image: true,
              label: semanticLabel,
              child: Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: radius,
                  border: Border.all(color: colors.line),
                  boxShadow: [
                    // Accent glow that brightens as the page comes into focus.
                    BoxShadow(
                      color: colors.primary.withValues(alpha: 0.22 * focus),
                      blurRadius: 48,
                      spreadRadius: -6,
                      offset: const Offset(0, 18),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: radius,
                  child: Transform.translate(
                    offset: Offset(shift, 0),
                    child: OnboardingSceneView(scene: scene),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
