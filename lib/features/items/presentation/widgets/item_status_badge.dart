import 'package:flutter/material.dart';

import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/item.dart';

/// "Lent to Ana" or "Missing"; null for items that are in place.
String? itemStatusLabel(Item item, AppLocalizations l10n) {
  final lentTo = item.lentTo;
  return switch (item.status) {
    ItemStatus.inPlace => null,
    ItemStatus.lent when lentTo != null => l10n.lentToNamed(lentTo),
    _ => l10n.itemStatus(item.status.storageValue),
  };
}

/// Small "Lent to Ana" / "Missing" marker for list rows. Shows nothing for
/// items that are in place.
class ItemStatusBadge extends StatelessWidget {
  const ItemStatusBadge({required this.item, super.key});

  final Item item;

  @override
  Widget build(BuildContext context) {
    final label = itemStatusLabel(item, context.l10n);
    if (label == null) return const SizedBox.shrink();
    final colors = AppColors.of(context);
    final icon = item.status == ItemStatus.lent
        ? Icons.outbox_outlined
        : Icons.help_outline;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.warning.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs / 2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: colors.warning),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
