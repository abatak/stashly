import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/utils/app_accessibility.dart';
import '../../../../core/extensions/date_time_extensions.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/page_sections.dart';
import '../../../items/data/models/item.dart';
import '../../../items/presentation/widgets/item_status_badge.dart';
import '../../../items/presentation/widgets/item_thumbnail.dart';
import '../../../locations/data/models/location_path_format.dart';
import '../providers/home_overview_provider.dart';
import '../../../../core/utils/load_status.dart';

/// The last few items stashed, in one card, or a nudge to add the first.
class HomeRecentSection extends StatelessWidget {
  const HomeRecentSection({
    required this.onQuickAdd,
    required this.onShowHistory,
    required this.onOpenItem,
    super.key,
  });

  final VoidCallback onQuickAdd;
  final VoidCallback onShowHistory;
  final ValueChanged<Item> onOpenItem;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final recent = context.select((HomeOverviewProvider p) => p.recentItems);
    final status = context.select((HomeOverviewProvider p) => p.status);
    if (status != LoadStatus.ready) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final now = DateTime.now();
    final locale = Localizations.localeOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          l10n.recentlyStashed,
          actionLabel: l10n.navHistory,
          onAction: onShowHistory,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (recent.isEmpty)
          GroupedCard(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.nothingAddedYet, style: textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.startByAddingFirstItem,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        onPressed: onQuickAdd,
                        icon: const Icon(Icons.add_rounded),
                        label: Text(l10n.addItem),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          )
        else
          GroupedCard(
            children: [
              for (final entry in recent)
                _RecentRow(
                  key: ValueKey(entry.item.id),
                  entry: entry,
                  age: entry.item.createdAt.toAgeLabel(
                    now: now,
                    l10n: l10n,
                    locale: locale,
                  ),
                  onTap: () => onOpenItem(entry.item),
                ),
            ],
          ),
      ],
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({
    required this.entry,
    required this.age,
    required this.onTap,
    super.key,
  });

  final RecentItem entry;
  final String age;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final item = entry.item;
    final path = entry.locationPath;
    final status = itemStatusLabel(item, l10n);

    return GroupedRow(
      onTap: onTap,
      semanticLabel: itemSemanticsLabel(
        name: item.name,
        locationPath: path.isEmpty
            ? l10n.locationUnavailable
            : spokenPath(path.map((location) => location.name)),
        tags: entry.tags.map((tag) => tag.name),
        status: status,
        l10n: l10n,
      ),
      leading: ItemThumbnail(
        itemId: item.id,
        file: entry.photoFile,
        size: AppSpacing.rowLeading,
      ),
      title: item.name,
      subtitle: status != null
          ? Align(
              alignment: AlignmentDirectional.centerStart,
              child: ItemStatusBadge(item: item),
            )
          : Text(
              path.isEmpty
                  ? l10n.locationUnavailable
                  : formatLocationPath(path),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
      trailing: ExcludeSemantics(
        child: Text(
          age,
          style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
        ),
      ),
    );
  }
}
