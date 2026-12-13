import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../items/data/models/item.dart';
import '../providers/search_discover_provider.dart';
import '../providers/search_provider.dart';

/// All, Lent out, Missing, Has photo and the chosen tag, in a row that
/// scrolls sideways. Sized by its chips, so large text is never clipped.
class SearchFilterBar extends StatelessWidget {
  const SearchFilterBar({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final search = context.read<SearchProvider>();
    final status = context.select((SearchProvider p) => p.selectedStatus);
    final hasPhoto = context.select((SearchProvider p) => p.hasPhoto);
    final tagId = context.select((SearchProvider p) => p.selectedTagId);
    final tags = context.select((SearchProvider p) => p.availableTags);
    final lent = context.select((SearchDiscoverProvider p) => p.lentCount);
    final missing = context.select(
      (SearchDiscoverProvider p) => p.missingCount,
    );
    final tagName = tags.where((tag) => tag.id == tagId).firstOrNull?.name;

    void toggleStatus(ItemStatus value) =>
        search.selectStatus(status == value ? null : value);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md + 4),
      child: Row(
        children: [
          FilterPill(
            label: l10n.filterAll,
            selected: status == null && !hasPhoto && tagId == null,
            onTap: search.clearFilters,
          ),
          FilterPill(
            label: l10n.statLentShort,
            dot: colors.warning,
            count: lent,
            selected: status == ItemStatus.lent,
            onTap: () => toggleStatus(ItemStatus.lent),
          ),
          FilterPill(
            label: l10n.statMissingShort,
            dot: colors.error,
            count: missing,
            selected: status == ItemStatus.missing,
            onTap: () => toggleStatus(ItemStatus.missing),
          ),
          FilterPill(
            label: l10n.filterHasPhoto,
            selected: hasPhoto,
            onTap: () => search.selectHasPhoto(!hasPhoto),
          ),
          if (tagName != null)
            FilterPill(
              label: '#$tagName',
              selected: true,
              icon: Icons.close_rounded,
              semanticLabel: l10n.removeTagNamed(tagName),
              onTap: () => search.selectTag(null),
            ),
        ],
      ),
    );
  }
}

/// A filter chip: inverted when selected, with an optional colored dot,
/// count or trailing icon.
class FilterPill extends StatelessWidget {
  const FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.dot,
    this.count,
    this.icon,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? dot;
  final int? count;
  final IconData? icon;
  final String? semanticLabel;

  static const double _sideMargins = 2 * (AppSpacing.md + 4);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final foreground = selected ? colors.background : colors.textPrimary;
    final radius = BorderRadius.circular(AppSpacing.radiusMd - 2);
    final count = this.count;
    final dot = this.dot;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
      child: Semantics(
        button: true,
        selected: selected,
        label: semanticLabel ?? (count == null ? label : '$label, $count'),
        excludeSemantics: true,
        child: Material(
          color: selected ? colors.textPrimary : colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: selected ? BorderSide.none : BorderSide(color: colors.line),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            // Never wider than the screen, so a long tag name is cut short
            // instead of overflowing (also inside a sideways scroll).
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: 40,
                maxWidth: MediaQuery.sizeOf(context).width - _sideMargins,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (dot != null) ...[
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: dot,
                          shape: BoxShape.circle,
                        ),
                        child: const SizedBox.square(dimension: 8),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelLarge?.copyWith(
                          color: foreground,
                        ),
                      ),
                    ),
                    if (count != null) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '$count',
                        style: textTheme.labelLarge?.copyWith(
                          color: selected
                              ? colors.background
                              : colors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    if (icon case final icon?) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Icon(icon, size: 16, color: foreground),
                    ],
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
