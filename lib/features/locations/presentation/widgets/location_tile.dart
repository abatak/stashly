import 'package:flutter/material.dart';

import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/icon_tile.dart';
import '../../domain/entities/location.dart';
import '../../domain/entities/location_summary.dart';
import '../room_templates.dart';

enum _LocationAction { rename, delete }

class LocationTile extends StatelessWidget {
  const LocationTile({
    required this.location,
    required this.onOpen,
    required this.onRename,
    required this.onDelete,
    this.summary,
    this.index = 0,
    super.key,
  });

  final Location location;

  /// How much the location holds, shown under its name when known.
  final LocationSummary? summary;

  /// Position in the list, for the accent of places that are not a room.
  final int index;
  final VoidCallback onOpen;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final (icon, tone) = placeStyle(location.name, l10n, index);
    final summary = this.summary;
    final details = summary == null
        ? null
        : summary.childCount == 0
        ? l10n.itemCount(summary.itemCount)
        : l10n.spaceSummary(
            l10n.itemCount(summary.itemCount),
            l10n.spotCount(summary.childCount),
          );

    return GlassCard(
      elevated: false,
      margin: GlassCard.listMargin,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md - 2,
        AppSpacing.md - 4,
        AppSpacing.xs,
        AppSpacing.md - 4,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: l10n.openNamed(location.name),
              value: details,
              hint: l10n.opensThisLocation,
              excludeSemantics: true,
              child: InkWell(
                onTap: onOpen,
                child: Row(
                  children: [
                    IconTile(icon, tone: tone, size: AppSpacing.rowLeading),
                    const SizedBox(width: AppSpacing.md - 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            location.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall,
                          ),
                          if (details != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              details,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: colors.textSecondary),
                  ],
                ),
              ),
            ),
          ),
          PopupMenuButton<_LocationAction>(
            tooltip: l10n.optionsForNamed(location.name),
            onSelected: (action) => switch (action) {
              _LocationAction.rename => onRename(),
              _LocationAction.delete => onDelete(),
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _LocationAction.rename,
                child: Semantics(
                  label: l10n.renameNamed(location.name),
                  button: true,
                  excludeSemantics: true,
                  child: ListTile(
                    leading: const Icon(Icons.edit_outlined),
                    title: Text(l10n.rename),
                  ),
                ),
              ),
              PopupMenuItem(
                value: _LocationAction.delete,
                child: Semantics(
                  label: l10n.deleteNamedAction(location.name),
                  button: true,
                  excludeSemantics: true,
                  child: ListTile(
                    leading: const Icon(Icons.delete_outline),
                    title: Text(l10n.delete),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
