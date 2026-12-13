import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/dashed_outline.dart';
import '../../../../core/widgets/icon_tile.dart';
import 'room_templates.dart';

/// One-tap rooms in a grid (two columns on phones, one with very large
/// text), then a dashed button for a place with any other name.
class RoomTemplateGrid extends StatelessWidget {
  const RoomTemplateGrid({
    required this.rooms,
    required this.onAddRoom,
    required this.onAddCustom,
    super.key,
  });

  final List<RoomTemplate> rooms;
  final ValueChanged<RoomTemplate> onAddRoom;
  final VoidCallback onAddCustom;

  /// Narrowest room button, at 1x text, that keeps its name readable.
  static const double _minTileWidth = 150;
  static const double _gap = AppSpacing.md - 6;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = math.max(
          1,
          math.min(3, constraints.maxWidth ~/ (_minTileWidth * textScale)),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var start = 0; start < rooms.length; start += columns)
              Padding(
                padding: const EdgeInsets.only(bottom: _gap),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = start; i < start + columns; i++) ...[
                        if (i > start) const SizedBox(width: _gap),
                        Expanded(
                          child: i < rooms.length
                              ? _RoomButton(
                                  room: rooms[i],
                                  onTap: () => onAddRoom(rooms[i]),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.xs),
            DashedOutline(
              color: colors.line,
              radius: AppSpacing.radiusTile,
              child: TextButton.icon(
                onPressed: onAddCustom,
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  foregroundColor: colors.textPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusTile),
                  ),
                ),
                icon: Icon(Icons.add_rounded, color: colors.primary),
                label: Text(l10n.customLocation),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RoomButton extends StatelessWidget {
  const _RoomButton({required this.room, required this.onTap});

  final RoomTemplate room;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final name = room.label(l10n);
    final radius = BorderRadius.circular(AppSpacing.radiusTile);
    return Semantics(
      button: true,
      label: l10n.addRoomNamed(name),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: radius,
          border: Border.all(color: colors.line),
          boxShadow: colors.cardShadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
                child: Row(
                  children: [
                    IconTile(room.icon, tone: room.tone, size: 36),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    Icon(
                      Icons.add_rounded,
                      size: 16,
                      color: colors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
