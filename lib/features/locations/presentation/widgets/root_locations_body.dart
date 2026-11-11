import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/layout/insets.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/status_message.dart';
import '../../domain/entities/location.dart';
import '../providers/location_list_provider.dart';
import 'location_tile.dart';

/// The top-level locations, shown on the Locations tab.
class RootLocationsBody extends StatelessWidget {
  const RootLocationsBody({
    required this.onOpenLocation,
    required this.onRenameLocation,
    required this.onDeleteLocation,
    super.key,
  });

  final ValueChanged<Location> onOpenLocation;
  final ValueChanged<Location> onRenameLocation;
  final ValueChanged<Location> onDeleteLocation;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final children = context.select((LocationListProvider p) => p.children);

    if (children.isEmpty) {
      return StatusMessage(
        icon: Icons.place_outlined,
        title: l10n.noLocationsYet,
        message: l10n.noLocationsYetMessage,
      );
    }
    return ListView.builder(
      padding: pageScrollPadding(
        context,
        horizontal: 0,
        top: 0,
        bottomExtra: AppSpacing.fabClearance,
      ),
      itemCount: children.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) return _LocationsHeader(count: children.length);
        final location = children[index - 1];
        return LocationTile(
          key: ValueKey(location.id),
          location: location,
          onOpen: () => onOpenLocation(location),
          onRename: () => onRenameLocation(location),
          onDelete: () => onDeleteLocation(location),
        );
      },
    );
  }
}

/// How many top-level places there are; the app bar already says
/// "Locations".
class _LocationsHeader extends StatelessWidget {
  const _LocationsHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Text(
        context.l10n.placeCount(count),
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}
