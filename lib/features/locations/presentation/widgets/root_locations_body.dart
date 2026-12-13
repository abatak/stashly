import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/utils/insets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/icon_tile.dart';
import '../../../../core/widgets/page_sections.dart';
import '../../../moving/presentation/widgets/moving_entry.dart';
import '../../data/models/location.dart';
import '../providers/location_list_provider.dart';
import 'room_templates.dart';
import 'location_tile.dart';
import 'nested_address_art.dart';
import 'room_template_grid.dart';

/// The Places tab: the top-level places, or an explanation when there are
/// none yet, followed by one-tap rooms and a custom place.
class RootLocationsBody extends StatelessWidget {
  const RootLocationsBody({
    required this.onAddLocation,
    required this.onAddRoom,
    required this.onOpenLocation,
    required this.onRenameLocation,
    required this.onDeleteLocation,
    super.key,
  });

  /// Asks for a name for a new top-level place.
  final VoidCallback onAddLocation;

  /// Creates a top-level place named after a room template.
  final ValueChanged<RoomTemplate> onAddRoom;
  final ValueChanged<Location> onOpenLocation;
  final ValueChanged<Location> onRenameLocation;
  final ValueChanged<Location> onDeleteLocation;

  static const double _side = AppSpacing.md + 4;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.read<LocationListProvider>();
    final children = context.select((LocationListProvider p) => p.children);
    final taken = {for (final child in children) child.name.toLowerCase()};
    final rooms = [
      for (final room in RoomTemplate.values)
        if (!taken.contains(room.label(l10n).toLowerCase())) room,
    ];

    Widget padded(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: _side),
      child: child,
    );

    return ListView(
      padding: pageScrollPadding(context, horizontal: 0, top: 0),
      children: [
        TabHeader(
          title: l10n.locations,
          subtitle: l10n.placesSubtitle,
          actions: [
            SquareIconButton(
              icon: Icons.add_rounded,
              tooltip: l10n.addLocation,
              tone: AppTone.primary,
              onPressed: onAddLocation,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg - 2),
        if (children.isEmpty)
          padded(const _MapYourHomeCard())
        else
          for (final (index, location) in children.indexed)
            LocationTile(
              key: ValueKey(location.id),
              location: location,
              summary: provider.summaryOf(location.id),
              index: index,
              onOpen: () => onOpenLocation(location),
              onRename: () => onRenameLocation(location),
              onDelete: () => onDeleteLocation(location),
            ),
        const SizedBox(height: AppSpacing.md),
        padded(const MovingEntry()),
        const SizedBox(height: AppSpacing.lg - 2),
        padded(
          SectionHeader(children.isEmpty ? l10n.startWithARoom : l10n.addARoom),
        ),
        const SizedBox(height: AppSpacing.md - 4),
        padded(
          RoomTemplateGrid(
            rooms: rooms,
            onAddRoom: onAddRoom,
            onAddCustom: onAddLocation,
          ),
        ),
      ],
    );
  }
}

/// Explains places, rooms and spots with a small nested-address picture.
class _MapYourHomeCard extends StatelessWidget {
  const _MapYourHomeCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg + 4),
        border: Border.all(color: colors.line),
        boxShadow: colors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NestedAddressArt(
            place: l10n.navHome,
            room: l10n.roomBedroom,
            spot: l10n.exampleSpot,
          ),
          const SizedBox(height: AppSpacing.md),
          Semantics(
            header: true,
            child: Text(l10n.mapOutYourHome, style: textTheme.titleLarge),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.mapOutYourHomeMessage,
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
