import 'package:flutter/material.dart';

import '../../domain/entities/item.dart';
import 'item_status_badge.dart';
import 'item_thumbnail.dart';
import '../../../../core/accessibility/app_accessibility.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../tags/domain/entities/tag.dart';
import '../../../tags/presentation/widgets/tag_chips.dart';

class ItemTile extends StatelessWidget {
  const ItemTile({
    required this.item,
    required this.onTap,
    this.tags = const [],
    this.locationPath,
    this.photoFile,
    super.key,
  });

  final Item item;
  final VoidCallback onTap;
  final List<Tag> tags;
  final String? locationPath;

  /// The cover photo file, shown instead of the item icon.
  final String? photoFile;

  @override
  Widget build(BuildContext context) {
    final notes = item.notes;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return GlassCard(
      onTap: onTap,
      elevated: false,
      margin: GlassCard.listMargin,
      padding: const EdgeInsets.all(AppSpacing.md),
      semanticLabel: itemSemanticsLabel(
        name: item.name,
        locationPath: locationPath,
        notes: notes,
        tags: tags.map((tag) => tag.name),
        status: itemStatusLabel(item, context.l10n),
        l10n: context.l10n,
      ),
      excludeChildSemantics: true,
      child: Row(
        children: [
          ItemThumbnail(itemId: item.id, file: photoFile),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium,
                ),
                ItemStatusBadge(item: item),
                if (notes != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    notes,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
                if (tags.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  TagListWrap(tags),
                ],
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
        ],
      ),
    );
  }
}
