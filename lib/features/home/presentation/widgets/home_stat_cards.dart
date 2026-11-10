import 'package:flutter/material.dart';

import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_card.dart';

/// One overview number: icon, value and what it counts.
typedef HomeStat = (IconData icon, String value, String label);

/// Three stat cards side by side, or stacked rows when each card would be
/// too narrow (small phones, large text).
class HomeStatCards extends StatelessWidget {
  const HomeStatCards({required this.stats, super.key});

  final List<HomeStat> stats;

  /// Narrowest card, at 1x text, that still reads well side by side.
  static const double _minCardWidth = 96;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, constraints) {
        final gaps = AppSpacing.sm * (stats.length - 1);
        final cardWidth = (constraints.maxWidth - gaps) / stats.length;
        final stacked = cardWidth < _minCardWidth * textScale;
        if (stacked) {
          return Column(
            children: [
              for (final (icon, value, label) in stats)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _StatCard(
                    icon: icon,
                    value: value,
                    label: label,
                    horizontal: true,
                  ),
                ),
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, (icon, value, label)) in stats.indexed) ...[
                if (index > 0) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _StatCard(icon: icon, value: value, label: label),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    this.horizontal = false,
  });

  final IconData icon;
  final String value;
  final String label;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final labelText = Text(
      label,
      textAlign: horizontal ? TextAlign.start : TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: textTheme.labelLarge?.copyWith(color: colors.textSecondary),
    );
    final valueText = Text(
      value,
      textAlign: TextAlign.center,
      style: textTheme.headlineSmall,
    );

    return Semantics(
      label: l10n.statCardLabel(value, label),
      excludeSemantics: true,
      child: GlassCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: horizontal
            ? Row(
                children: [
                  GlassLeadingIcon(icon),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: labelText),
                  const SizedBox(width: AppSpacing.sm),
                  valueText,
                ],
              )
            : Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          icon,
                          size: AppSpacing.iconSm,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(child: valueText),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  labelText,
                ],
              ),
      ),
    );
  }
}
