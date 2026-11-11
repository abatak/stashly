import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'icon_tile.dart';

/// A 44 px square icon button: tinted with [tone], or a plain card when
/// [tone] is null.
class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.tone,
    this.circle = false,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final AppTone? tone;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tone = this.tone;
    final radius = BorderRadius.circular(
      circle ? AppSpacing.touchTarget / 2 : AppSpacing.radiusMd,
    );
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tone == null ? colors.surface : colors.soft(tone),
            borderRadius: radius,
            border: tone == null ? Border.all(color: colors.line) : null,
            boxShadow: tone == null ? colors.cardShadow : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: SizedBox.square(
                dimension: AppSpacing.touchTarget,
                child: Icon(
                  icon,
                  size: 20,
                  color: tone == null
                      ? colors.textPrimary
                      : colors.strong(tone),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small rounded label such as "Lent to Ana".
class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {required this.tone, super.key});

  final String label;
  final AppTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.soft(tone),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 2,
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: colors.strong(tone)),
        ),
      ),
    );
  }
}
