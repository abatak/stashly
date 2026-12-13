import 'package:flutter/material.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/icon_tile.dart';

/// One overview number: what it counts, how to show it and where it leads.
class HomeStat {
  const HomeStat({
    required this.icon,
    required this.tone,
    required this.value,
    required this.label,
    required this.onTap,
    this.semanticLabel,
  });

  final IconData icon;
  final AppTone tone;
  final int value;
  final String label;
  final VoidCallback onTap;

  /// Read instead of "value label", e.g. "1 place" rather than "1 Places".
  final String? semanticLabel;
}

/// Small count tiles in one row, or two rows of two when a tile would be
/// too narrow for its label (small phones, large text).
class HomeStatCards extends StatelessWidget {
  const HomeStatCards({required this.stats, super.key});

  final List<HomeStat> stats;

  /// Narrowest tile, at 1x text, that still reads well.
  static const double _minTileWidth = 74;
  static const double _gap = AppSpacing.sm;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, constraints) {
        final perRow =
            (constraints.maxWidth - _gap * (stats.length - 1)) / stats.length <
                _minTileWidth * textScale
            ? 2
            : stats.length;
        return Column(
          children: [
            for (var start = 0; start < stats.length; start += perRow) ...[
              if (start > 0) const SizedBox(height: _gap),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = start; i < start + perRow; i++) ...[
                      if (i > start) const SizedBox(width: _gap),
                      Expanded(
                        child: i < stats.length
                            ? _StatTile(stat: stats[i])
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.stat});

  final HomeStat stat;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppSpacing.radiusTile);
    final value = '${stat.value}';
    return Semantics(
      button: true,
      label: stat.semanticLabel ?? l10n.statCardLabel(value, stat.label),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: radius,
          border: Border.all(color: colors.line),
          boxShadow: colors.cardShadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: stat.onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconTile(stat.icon, tone: stat.tone, size: 26),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    value,
                    maxLines: 1,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    stat.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
