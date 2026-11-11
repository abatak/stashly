import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../items/domain/entities/item.dart';
import '../../../search/presentation/providers/search_provider.dart';
import '../../../search/presentation/widgets/search_result_tile.dart';
import '../providers/home_overview_provider.dart';

/// The last few items added, or a nudge to add the first one.
class HomeRecentSection extends StatelessWidget {
  const HomeRecentSection({
    required this.onQuickAdd,
    required this.onOpenItem,
    super.key,
  });

  final VoidCallback onQuickAdd;
  final ValueChanged<Item> onOpenItem;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final recent = context.select((HomeOverviewProvider p) => p.recentItems);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Semantics(
            header: true,
            child: Text(l10n.recentlyAdded, style: textTheme.titleMedium),
          ),
        ),
        if (recent.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.nothingAddedYet, style: textTheme.bodyLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.startByAddingFirstItem,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.of(context).textSecondary,
                  ),
                ),
                TextButton(onPressed: onQuickAdd, child: Text(l10n.addItem)),
              ],
            ),
          )
        else ...[
          for (final entry in recent)
            SearchResultTile(
              key: ValueKey(entry.item.id),
              result: ItemSearchResult(
                item: entry.item,
                locationPath: entry.locationPath,
                tags: entry.tags,
                photoFile: entry.photoFile,
              ),
              onTap: () => onOpenItem(entry.item),
            ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}
