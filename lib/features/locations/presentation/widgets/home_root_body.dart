import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/accessibility/app_accessibility.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/l10n/localize_failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../home/presentation/providers/home_overview_provider.dart';
import '../../../home/presentation/widgets/home_stat_cards.dart';
import '../../../items/domain/entities/item.dart';
import '../../../labels/presentation/widgets/scan_label_button.dart';
import '../../../search/presentation/providers/search_provider.dart';
import '../../../search/presentation/widgets/search_result_tile.dart';
import '../../domain/entities/location.dart';
import '../providers/location_list_provider.dart';
import 'location_tile.dart';

class HomeRootBody extends StatelessWidget {
  const HomeRootBody({
    required this.onSearch,
    required this.onScan,
    required this.onQuickAdd,
    required this.onOpenLocation,
    required this.onRenameLocation,
    required this.onDeleteLocation,
    required this.onOpenItem,
    super.key,
  });

  final VoidCallback onSearch;
  final VoidCallback onScan;
  final VoidCallback onQuickAdd;
  final ValueChanged<Location> onOpenLocation;
  final ValueChanged<Location> onRenameLocation;
  final ValueChanged<Location> onDeleteLocation;
  final ValueChanged<Item> onOpenItem;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final children = context.select((LocationListProvider p) => p.children);

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          sliver: SliverToBoxAdapter(
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: GlassSearchBar(onTap: onSearch)),
                  const SizedBox(width: AppSpacing.sm),
                  ScanLabelButton(onTap: onScan),
                ],
              ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: _OverviewSection()),
        SliverToBoxAdapter(
          child: _RecentlyAddedSection(
            onQuickAdd: onQuickAdd,
            onOpenItem: onOpenItem,
          ),
        ),
        SliverToBoxAdapter(child: _LocationsHeader(count: children.length)),
        if (children.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.fabClearance),
              child: StatusMessage(
                icon: Icons.place_outlined,
                title: l10n.noLocationsYet,
                message: l10n.noLocationsYetMessage,
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.only(bottom: AppSpacing.fabClearance),
            sliver: SliverList.builder(
              itemCount: children.length,
              itemBuilder: (context, index) {
                final location = children[index];
                return LocationTile(
                  key: ValueKey(location.id),
                  location: location,
                  onOpen: () => onOpenLocation(location),
                  onRename: () => onRenameLocation(location),
                  onDelete: () => onDeleteLocation(location),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _OverviewSection extends StatelessWidget {
  const _OverviewSection();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = context.select((HomeOverviewProvider p) => p.status);
    if (status == HomeOverviewStatus.loading) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: AccessibleProgress(label: l10n.loading),
      );
    }
    if (status == HomeOverviewStatus.error) {
      final provider = context.read<HomeOverviewProvider>();
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: StatusMessage(
          icon: Icons.error_outline,
          title: l10n.couldNotLoadYourSpace,
          message: localizeMessage(l10n, provider.errorMessage),
          actionLabel: l10n.tryAgain,
          onAction: provider.load,
          isError: true,
        ),
      );
    }

    final items = context.select((HomeOverviewProvider p) => p.itemCount);
    final locations = context.select(
      (HomeOverviewProvider p) => p.locationCount,
    );
    final reminders = context.select(
      (HomeOverviewProvider p) => p.reminderCount,
    );
    final textTheme = Theme.of(context).textTheme;
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(l10n.yourSpace, style: textTheme.titleMedium),
          ),
          const SizedBox(height: AppSpacing.sm),
          HomeStatCards(
            stats: [
              (Icons.inventory_2_outlined, '$items', l10n.statItems(items)),
              (
                Icons.place_outlined,
                '$locations',
                l10n.statLocations(locations),
              ),
              (
                Icons.notifications_none_outlined,
                '$reminders',
                l10n.statReminders(reminders),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.activeRemindersOnly,
            style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _RecentlyAddedSection extends StatelessWidget {
  const _RecentlyAddedSection({
    required this.onQuickAdd,
    required this.onOpenItem,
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
              ),
              onTap: () => onOpenItem(entry.item),
            ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

class _LocationsHeader extends StatelessWidget {
  const _LocationsHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Semantics(
        header: true,
        label: l10n.locationsPlaces(count),
        child: Row(
          children: [
            Expanded(
              child: Text(
                l10n.locations,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    l10n.placeCount(count),
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
