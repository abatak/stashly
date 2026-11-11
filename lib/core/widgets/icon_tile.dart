import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// The accent families of the palette, each a strong color on a soft tint.
enum AppTone { primary, warning, error, success, violet, neutral }

extension AppToneColors on AppColors {
  /// Icon or text color for [tone].
  Color strong(AppTone tone) => switch (tone) {
    AppTone.primary => primary,
    AppTone.warning => warning,
    AppTone.error => error,
    AppTone.success => success,
    AppTone.violet => violet,
    AppTone.neutral => textPrimary,
  };

  /// Tile or pill background for [tone].
  Color soft(AppTone tone) => switch (tone) {
    AppTone.primary => primarySoft,
    AppTone.warning => warningSoft,
    AppTone.error => errorSoft,
    AppTone.success => successSoft,
    AppTone.violet => violetSoft,
    AppTone.neutral => raised,
  };
}

/// An icon on a rounded, tinted square, as used on cards and list rows.
/// Decorative: the row or button around it carries the meaning.
class IconTile extends StatelessWidget {
  const IconTile(
    this.icon, {
    this.tone = AppTone.primary,
    this.size = AppSpacing.iconTile,
    super.key,
  });

  final IconData icon;
  final AppTone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.soft(tone),
            borderRadius: BorderRadius.circular(size * 0.32),
          ),
          child: Icon(icon, size: size * 0.5, color: colors.strong(tone)),
        ),
      ),
    );
  }
}
