import 'package:flutter/material.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_card.dart';
import '../providers/trash_provider.dart';

/// One trashed item: name, where it was, days left, and its actions.
class TrashedItemTile extends StatelessWidget {
  const TrashedItemTile({
    required this.entry,
    required this.enabled,
    required this.onRestore,
    required this.onDeleteForever,
    super.key,
  });

  final TrashedItem entry;
  final bool enabled;
  final VoidCallback onRestore;
  final VoidCallback onDeleteForever;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final name = entry.item.name;

    return GlassCard(
      elevated: false,
      margin: GlassCard.listMargin,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          const GlassLeadingIcon(Icons.delete_outline),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium,
                ),
                if (entry.locationPath.isNotEmpty)
                  Text(
                    entry.locationPath,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                Text(
                  l10n.trashDaysLeft(entry.daysLeft),
                  style: textTheme.labelMedium?.copyWith(
                    color: entry.daysLeft <= 3
                        ? colors.warning
                        : colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.restoreNamed(name),
            icon: Icon(Icons.restore, color: colors.primary),
            onPressed: enabled ? onRestore : null,
          ),
          IconButton(
            tooltip: l10n.deleteForeverNamed(name),
            icon: Icon(Icons.delete_forever_outlined, color: colors.error),
            onPressed: enabled ? onDeleteForever : null,
          ),
        ],
      ),
    );
  }
}
