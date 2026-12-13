import 'package:flutter/material.dart';

import '../../../../core/extensions/date_time_extensions.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../items/data/models/item_activity.dart';
import '../../../items/presentation/widgets/item_event_description.dart';

/// One history event: what happened, to which item and when.
class ActivityTile extends StatelessWidget {
  const ActivityTile({required this.activity, required this.onTap, super.key});

  final ItemActivity activity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final (:icon, :title, :detail) = describeItemEvent(
      activity.event,
      l10n: l10n,
      locale: locale,
    );
    final time = activity.event.at.toTimeLabel(locale: locale);
    final trashed = activity.isTrashed ? l10n.activityInTrash : null;

    return GlassCard(
      margin: GlassCard.listMargin,
      padding: const EdgeInsets.all(AppSpacing.md),
      elevated: false,
      onTap: onTap,
      semanticLabel: [
        activity.itemName,
        title,
        ?detail,
        ?trashed,
        time,
      ].join('. '),
      excludeChildSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassLeadingIcon(icon),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity.itemName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(title, style: textTheme.bodyMedium),
                if (detail != null)
                  Text(
                    detail,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                if (trashed != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          size: AppSpacing.iconSm,
                          color: colors.warning,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            trashed,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelMedium?.copyWith(
                              color: colors.warning,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            time,
            style: textTheme.labelMedium?.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
