import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/utils/app_accessibility.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/errors/localize_failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../items/data/models/item.dart';
import '../../../items/presentation/providers/item_list_provider.dart';
import '../../../items/presentation/widgets/item_tile.dart';
import '../../data/models/location.dart';
import '../providers/location_list_provider.dart';
import 'location_tile.dart';
import '../../../../core/utils/load_status.dart';
import '../../../../core/widgets/accessible_progress.dart';

/// Sub-locations and items stored directly inside a (non-root) location.
class LocationContentsView extends StatelessWidget {
  const LocationContentsView({
    required this.onAddLocation,
    required this.onOpenLocation,
    required this.onRenameLocation,
    required this.onDeleteLocation,
    required this.onOpenItem,
    super.key,
  });

  final VoidCallback onAddLocation;
  final ValueChanged<Location> onOpenLocation;
  final ValueChanged<Location> onRenameLocation;
  final ValueChanged<Location> onDeleteLocation;
  final ValueChanged<Item> onOpenItem;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final itemStatus = context.select((ItemListProvider p) => p.status);
    final children = context.select((LocationListProvider p) => p.children);
    final items = context.select((ItemListProvider p) => p.items);

    switch (itemStatus) {
      case LoadStatus.loading:
        return AccessibleProgress(label: l10n.loading);
      case LoadStatus.error:
        final itemProvider = context.read<ItemListProvider>();
        return StatusMessage(
          icon: Icons.error_outline,
          title: l10n.couldNotLoadItems,
          message: localizeMessage(l10n, itemProvider.errorMessage),
          actionLabel: l10n.tryAgain,
          onAction: itemProvider.load,
          isError: true,
        );
      case LoadStatus.ready:
        break;
    }

    if (children.isEmpty && items.isEmpty) {
      final current = context.read<LocationListProvider>().currentLocation;
      return StatusMessage(
        icon: Icons.place_outlined,
        title: l10n.nothingInsideNamed(current?.name ?? ''),
        message: l10n.nothingInsideYetMessage,
        actionLabel: l10n.addLocation,
        onAction: onAddLocation,
      );
    }

    return CustomScrollView(
      slivers: [
        _SectionHeader(
          title: l10n.locations,
          action: TextButton.icon(
            onPressed: onAddLocation,
            icon: const Icon(Icons.add),
            label: Text(l10n.addLocation),
          ),
        ),
        if (children.isEmpty)
          _SectionHint(l10n.noSmallerSpots)
        else
          SliverList.builder(
            itemCount: children.length,
            itemBuilder: (context, index) {
              final location = children[index];
              return LocationTile(
                key: ValueKey(location.id),
                location: location,
                summary: context.read<LocationListProvider>().summaryOf(
                  location.id,
                ),
                index: index,
                onOpen: () => onOpenLocation(location),
                onRename: () => onRenameLocation(location),
                onDelete: () => onDeleteLocation(location),
              );
            },
          ),
        _SectionHeader(title: l10n.items),
        if (items.isEmpty)
          _SectionHint(l10n.noItemsHereYet)
        else
          SliverList.builder(
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return ItemTile(
                key: ValueKey(item.id),
                item: item,
                locationPath: spokenPath(
                  context.read<LocationListProvider>().path.map(
                    (location) => location.name,
                  ),
                ),
                tags: context.read<ItemListProvider>().tagsFor(item.id),
                photoFile: context.read<ItemListProvider>().photoFileFor(
                  item.id,
                ),
                onTap: () => onOpenItem(item),
              );
            },
          ),
        // Clear of the floating button and the navigation bar under it.
        SliverPadding(
          padding: EdgeInsets.only(
            bottom:
                AppSpacing.fabClearance + MediaQuery.paddingOf(context).bottom,
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.xs,
        ),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(color: AppColors.of(context).textSecondary),
                ),
              ),
            ),
            // The action may shrink and wrap so long translations and large
            // text never push it off screen.
            if (action case final action?)
              Flexible(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: action,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionHint extends StatelessWidget {
  const _SectionHint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.of(context).textSecondary),
        ),
      ),
    );
  }
}
