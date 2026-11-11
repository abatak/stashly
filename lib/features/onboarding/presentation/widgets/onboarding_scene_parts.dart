import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/icon_tile.dart';

// Static, non-interactive pieces for the onboarding scenes: small copies of
// the app's cards, rows, chips and counts.

class SceneCard extends StatelessWidget {
  const SceneCard({required this.child, this.highlighted = false, super.key});

  final Widget child;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusTile),
        border: Border.all(
          color: highlighted ? colors.primary : colors.line,
          width: highlighted ? 1.5 : 1,
        ),
        boxShadow: colors.cardShadow,
      ),
      child: child,
    );
  }
}

class SceneRow extends StatelessWidget {
  const SceneRow({
    required this.icon,
    required this.tone,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.trailingTone,
    this.highlighted = false,
    super.key,
  });

  final IconData icon;
  final AppTone tone;
  final String title;
  final String subtitle;
  final IconData trailing;
  final AppTone? trailingTone;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final trailingTone = this.trailingTone;
    return SceneCard(
      highlighted: highlighted,
      child: Row(
        children: [
          IconTile(icon, tone: tone, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            trailing,
            size: 20,
            color: trailingTone == null
                ? colors.textSecondary
                : colors.strong(trailingTone),
          ),
        ],
      ),
    );
  }
}

class ScenePill extends StatelessWidget {
  const ScenePill(this.label, {this.selected = false, this.dot, super.key});

  final String label;
  final bool selected;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final dot = this.dot;
    return Flexible(
      child: Container(
        margin: const EdgeInsetsDirectional.only(end: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? colors.textPrimary : colors.surface,
          borderRadius: BorderRadius.circular(10),
          border: selected ? null : Border.all(color: colors.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dot != null) ...[
              DecoratedBox(
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                child: const SizedBox.square(dimension: 7),
              ),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected ? colors.background : colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SceneStat extends StatelessWidget {
  const SceneStat(this.icon, this.tone, this.value, this.label, {super.key});

  final IconData icon;
  final AppTone tone;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: SceneCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconTile(icon, tone: tone, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SceneSpace extends StatelessWidget {
  const SceneSpace(this.icon, this.tone, this.name, this.summary, {super.key});

  final IconData icon;
  final AppTone tone;
  final String name;
  final String summary;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: SceneCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconTile(icon, tone: tone, size: 30),
            const SizedBox(height: 10),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleSmall,
            ),
            Text(
              summary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
