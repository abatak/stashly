import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/extensions/date_time_extensions.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/utils/insets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/icon_tile.dart';
import '../../../../core/widgets/page_sections.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../items/data/models/item.dart';
import '../providers/search_discover_provider.dart';
import '../providers/search_provider.dart';
import 'search_filter_bar.dart';

/// Search before anything is typed: recent searches, tags to browse and
/// items that need attention.
class SearchDiscoverView extends StatelessWidget {
  const SearchDiscoverView({
    required this.onSearchAgain,
    required this.onOpenItem,
    super.key,
  });

  /// Runs a recent search again.
  final ValueChanged<String> onSearchAgain;
  final ValueChanged<Item> onOpenItem;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final discover = context.read<SearchDiscoverProvider>();
    final recent = context.select(
      (SearchDiscoverProvider p) => p.recentSearches,
    );
    final tags = context.select((SearchDiscoverProvider p) => p.tagUsage);
    final attention = context.select((SearchDiscoverProvider p) => p.attention);

    if (recent.isEmpty && tags.isEmpty && attention.isEmpty) {
      return StatusMessage(
        icon: Icons.search,
        title: l10n.searchYourItems,
        message: l10n.searchYourItemsMessage,
      );
    }

    return ListView(
      padding: pageScrollPadding(
        context,
        horizontal: AppSpacing.md + 4,
        top: AppSpacing.sm,
      ),
      children: [
        if (recent.isNotEmpty) ...[
          SectionHeader(
            l10n.recentSearches,
            actionLabel: l10n.clearRecentSearches,
            onAction: discover.clearRecent,
          ),
          for (final query in recent)
            _RecentSearchRow(
              key: ValueKey(query),
              query: query,
              onTap: () => onSearchAgain(query),
              onRemove: () => discover.forget(query),
            ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (tags.isNotEmpty) ...[
          SectionHeader(l10n.browseByTag),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 0,
            runSpacing: AppSpacing.sm,
            children: [
              for (final usage in tags)
                FilterPill(
                  key: ValueKey(usage.tag.id),
                  label: '#${usage.tag.name}',
                  count: usage.itemCount,
                  selected: false,
                  onTap: () =>
                      context.read<SearchProvider>().selectTag(usage.tag.id),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (attention.isNotEmpty) ...[
          SectionHeader(l10n.needsAttention),
          const SizedBox(height: AppSpacing.sm),
          GroupedCard(
            children: [
              for (final result in attention)
                _AttentionRow(
                  key: ValueKey(result.item.id),
                  result: result,
                  onTap: () => onOpenItem(result.item),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _RecentSearchRow extends StatelessWidget {
  const _RecentSearchRow({
    required this.query,
    required this.onTap,
    required this.onRemove,
    super.key,
  });

  final String query;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Icon(
                    Icons.history_rounded,
                    size: 18,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.md - 4),
                  Expanded(
                    child: Text(
                      query,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: l10n.removeRecentSearch(query),
          icon: Icon(
            Icons.close_rounded,
            size: 18,
            color: colors.textSecondary,
          ),
          onPressed: onRemove,
        ),
      ],
    );
  }
}

class _AttentionRow extends StatelessWidget {
  const _AttentionRow({required this.result, required this.onTap, super.key});

  final ItemSearchResult result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final item = result.item;
    final lent = item.status == ItemStatus.lent;
    final detail = lent ? _lentDetail(context) : _missingDetail(l10n);
    return GroupedRow(
      onTap: onTap,
      semanticLabel: '${item.name}. $detail',
      leading: IconTile(
        lent ? Icons.north_east_rounded : Icons.help_outline_rounded,
        tone: lent ? AppTone.warning : AppTone.error,
        size: AppSpacing.rowLeading,
      ),
      title: item.name,
      subtitle: Text(
        detail,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: colors.textSecondary),
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: colors.textSecondary),
    );
  }

  String _lentDetail(BuildContext context) {
    final l10n = context.l10n;
    final item = result.item;
    final person = item.lentTo;
    final until = item.lentUntil;
    if (person == null) return l10n.itemStatus(item.status.storageValue);
    if (until == null) return l10n.lentToNamed(person);
    return l10n.lentToUntil(
      person,
      until.toDateLabel(locale: Localizations.localeOf(context)),
    );
  }

  String _missingDetail(AppLocalizations l10n) {
    final path = result.locationPath;
    if (path.isEmpty) return l10n.itemStatus(result.item.status.storageValue);
    return l10n.missingLastIn(path.last.name);
  }
}
