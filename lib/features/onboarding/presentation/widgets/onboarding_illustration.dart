import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/icon_tile.dart';
import 'onboarding_motion.dart';
import 'onboarding_scenes.dart';

/// Onboarding artwork: a rounded 4:3 card holding a small scene built from
/// the app's own pieces. While swiping, the card shrinks, tilts a little
/// and its scene drifts against the motion, so the pages feel layered.
///
/// The scene is built once; each frame only moves and repaints the card.
class OnboardingIllustration extends StatelessWidget {
  const OnboardingIllustration({
    required this.scene,
    required this.semanticLabel,
    required this.tone,
    required this.controller,
    required this.index,
    super.key,
  });

  final OnboardingScene scene;
  final String semanticLabel;
  final AppTone tone;
  final PageController controller;
  final int index;

  static const double _aspectRatio = 4 / 3;

  /// Largest tilt, in radians, a full page away.
  static const double _tilt = math.pi / 60;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final radius = BorderRadius.circular(AppSpacing.radiusXl);
    final glow = colors.strong(tone);
    final sceneView = RepaintBoundary(child: OnboardingSceneView(scene: scene));

    return LayoutBuilder(
      builder: (context, constraints) {
        // The largest 4:3 frame that fits, so the scene is never cropped
        // by the layout.
        final width = constraints.maxWidth
            .clamp(0.0, constraints.maxHeight * _aspectRatio)
            .toDouble();
        final height = width / _aspectRatio;

        return Center(
          child: Semantics(
            image: true,
            label: semanticLabel,
            child: AnimatedBuilder(
              animation: controller,
              child: sceneView,
              builder: (context, scene) {
                final offset = onboardingOffset(controller, index);
                final focus = 1 - offset.abs();
                final card = Container(
                  width: width,
                  height: height,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: radius,
                    border: Border.all(color: colors.line),
                    boxShadow: [
                      // Accent glow that brightens as the page comes in.
                      BoxShadow(
                        color: glow.withValues(alpha: 0.24 * focus),
                        blurRadius: 48,
                        spreadRadius: -6,
                        offset: const Offset(0, 18),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: radius,
                    child: reduceMotion
                        ? scene
                        : FractionalTranslation(
                            translation: Offset(-offset * 0.08, 0),
                            child: scene,
                          ),
                  ),
                );
                if (reduceMotion) return card;
                return Transform.rotate(
                  angle: -offset * _tilt,
                  child: Transform.scale(
                    scale: 0.9 + (0.1 * focus),
                    child: card,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// A soft glow behind the tour whose colour blends from one page's accent
/// to the next while swiping.
class OnboardingBackdrop extends StatelessWidget {
  const OnboardingBackdrop({
    required this.controller,
    required this.tones,
    super.key,
  });

  final PageController controller;
  final List<AppTone> tones;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final page = onboardingPage(controller)
                .clamp(0.0, tones.length - 1.0);
            final from = page.floor();
            final to = page.ceil();
            final color = Color.lerp(
              colors.strong(tones[from]),
              colors.strong(tones[to]),
              page - from,
            )!;
            return DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.45),
                  radius: 0.9,
                  colors: [
                    color.withValues(alpha: 0.16),
                    color.withValues(alpha: 0),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
