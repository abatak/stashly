import 'package:flutter/material.dart';

import '../../../../core/utils/app_accessibility.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/icon_tile.dart';
import '../../data/models/move.dart';

/// "3 of 10 unpacked" with a bar that fills as boxes are ticked off.
class MoveProgress extends StatelessWidget {
  const MoveProgress({required this.move, super.key});

  final Move move;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final share = move.boxCount == 0 ? 0.0 : move.unpackedCount / move.boxCount;
    final text = l10n.moveProgress(move.unpackedCount, move.boxCount);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$text · ${l10n.itemCount(move.itemCount)}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.xs),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: share),
            duration: motionAware(context, AppSpacing.theme),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => LinearProgressIndicator(
              value: value,
              minHeight: 8,
              semanticsLabel: text,
              color: move.isDone ? colors.success : colors.primary,
              backgroundColor: colors.raised,
            ),
          ),
        ),
      ],
    );
  }
}

/// A move in the list of moves.
class MoveCard extends StatelessWidget {
  const MoveCard({required this.move, required this.onTap, super.key});

  final Move move;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GlassCard(
      onTap: onTap,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm + 4),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          IconTile(
            move.isDone
                ? Icons.check_circle_outline_rounded
                : Icons.local_shipping_outlined,
            tone: move.isDone ? AppTone.success : AppTone.primary,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  move.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                MoveProgress(move: move),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}

/// One moving box: its number, what is in it and a tick for unpacked.
class MoveBoxTile extends StatelessWidget {
  const MoveBoxTile({
    required this.box,
    required this.onOpen,
    required this.onUnpackedChanged,
    super.key,
  });

  final MoveBox box;
  final VoidCallback onOpen;
  final ValueChanged<bool> onUnpackedChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final done = box.isUnpacked;
    return GlassCard(
      onTap: onOpen,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          // The number, large, as written on the box.
          AnimatedContainer(
            duration: motionAware(context, AppSpacing.fade),
            width: AppSpacing.iconLg,
            height: AppSpacing.iconLg,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: done ? colors.successSoft : colors.primarySoft,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xs),
                child: Text(
                  '${box.number}',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: done ? colors.success : colors.primary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  box.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    decoration: done ? TextDecoration.lineThrough : null,
                    color: done ? colors.textSecondary : null,
                  ),
                ),
                Text(
                  box.itemCount == 0
                      ? l10n.emptyBox
                      : l10n.itemCount(box.itemCount),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Semantics(
            label: done
                ? l10n.boxUnpacked(box.name)
                : l10n.boxNotUnpacked(box.name),
            excludeSemantics: true,
            checked: done,
            onTap: () => onUnpackedChanged(!done),
            child: Checkbox.adaptive(
              value: done,
              activeColor: colors.success,
              checkColor: colors.onPrimary,
              onChanged: (value) => onUnpackedChanged(value ?? false),
            ),
          ),
        ],
      ),
    );
  }
}
