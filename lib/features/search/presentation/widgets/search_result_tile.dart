import 'package:flutter/material.dart';

import '../../../../core/utils/app_accessibility.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../locations/data/models/location_path_format.dart';
import '../../../tags/presentation/widgets/tag_chips.dart';
import '../../../items/presentation/widgets/item_status_badge.dart';
import '../../../items/presentation/widgets/item_thumbnail.dart';
import '../providers/search_provider.dart';

class SearchResultTile extends StatelessWidget {
  const SearchResultTile({
    required this.result,
    required this.onTap,
    super.key,
  });

  final ItemSearchResult result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final path = result.locationPath;
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final pathLabel = path.isEmpty
        ? l10n.locationUnavailable
        : formatLocationPath(path);
    final spokenLocation = path.isEmpty
        ? l10n.locationUnavailable
        : spokenPath(path.map((location) => location.name));

    return GlassCard(
      onTap: onTap,
      elevated: false,
      margin: GlassCard.listMargin,
      padding: const EdgeInsets.all(AppSpacing.md),
      semanticLabel: itemSemanticsLabel(
        name: result.item.name,
        locationPath: spokenLocation,
        tags: result.tags.map((tag) => tag.name),
        status: itemStatusLabel(result.item, l10n),
        l10n: l10n,
      ),
      excludeChildSemantics: true,
      child: Row(
        children: [
          ItemThumbnail(itemId: result.item.id, file: result.photoFile),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium,
                ),
                ItemStatusBadge(item: result.item),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  pathLabel,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: path.isEmpty ? colors.warning : colors.textSecondary,
                  ),
                ),
                if (result.tags.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  TagListWrap(result.tags),
                ],
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: colors.textSecondary),
        ],
      ),
    );
  }
}
