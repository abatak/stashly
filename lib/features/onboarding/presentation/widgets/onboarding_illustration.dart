import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// Onboarding artwork: a rounded 4:3 picture that fills its frame, with a
/// soft accent glow behind it and a gentle parallax while swiping.
///
/// [offset] is how far this page is from the centre (-1 to 1); [focus] is
/// 1 when the page is fully on screen.
class OnboardingIllustration extends StatelessWidget {
  const OnboardingIllustration({
    required this.assetPath,
    required this.semanticLabel,
    this.focus = 1,
    this.offset = 0,
    super.key,
  });

  final String assetPath;
  final String semanticLabel;
  final double focus;
  final double offset;

  static const double _aspectRatio = 4 / 3;

  /// Extra zoom so the parallax shift never reveals the frame's edge.
  static const double _parallaxZoom = 1.12;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final scale = reduceMotion ? 1.0 : 0.94 + (0.06 * focus);
    final radius = BorderRadius.circular(AppSpacing.radiusXl);

    return LayoutBuilder(
      builder: (context, constraints) {
        // The largest 4:3 frame that fits, so the picture is never
        // letterboxed and never cropped by the layout.
        final width = constraints.maxWidth
            .clamp(0.0, constraints.maxHeight * _aspectRatio)
            .toDouble();
        final height = width / _aspectRatio;
        final shift = reduceMotion ? 0.0 : -offset * width * 0.06;
        // Decode at the size shown (zoom included), not the file's size.
        final decodeWidth =
            (width * _parallaxZoom * MediaQuery.devicePixelRatioOf(context))
                .ceil();

        return Center(
          child: Transform.scale(
            scale: scale,
            child: SizedBox(
              width: width,
              height: height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Accent glow that brightens as the page comes into focus.
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: radius,
                        boxShadow: [
                          BoxShadow(
                            color: colors.primary.withValues(
                              alpha: 0.28 * focus,
                            ),
                            blurRadius: 48,
                            spreadRadius: -4,
                            offset: const Offset(0, 18),
                          ),
                          ...colors.glassShadow,
                        ],
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Semantics(
                      image: true,
                      label: semanticLabel,
                      child: ClipRRect(
                        borderRadius: radius,
                        child: Transform.translate(
                          offset: Offset(shift, 0),
                          child: Transform.scale(
                            scale: _parallaxZoom,
                            child: Image.asset(
                              assetPath,
                              cacheWidth: decodeWidth > 0 ? decodeWidth : null,
                              fit: BoxFit.cover,
                              filterQuality: FilterQuality.medium,
                              gaplessPlayback: true,
                              excludeFromSemantics: true,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Hairline edge so the picture sits on the glass canvas.
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: radius,
                          border: Border.all(color: colors.glassBorder),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
