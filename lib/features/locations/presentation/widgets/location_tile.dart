import 'package:flutter/material.dart';

import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../domain/entities/location.dart';

enum _LocationAction { rename, delete }

class LocationTile extends StatelessWidget {
  const LocationTile({
    required this.location,
    required this.onOpen,
    required this.onRename,
    required this.onDelete,
    super.key,
  });

  final Location location;
  final VoidCallback onOpen;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;

    return GlassCard(
      elevated: false,
      margin: GlassCard.listMargin,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: l10n.openNamed(location.name),
              hint: l10n.opensThisLocation,
              excludeSemantics: true,
              child: InkWell(
                onTap: onOpen,
                child: Row(
                  children: [
                    const GlassLeadingIcon(Icons.place_outlined),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        location.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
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
