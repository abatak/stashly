import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/formatting/date_formatting.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/item_event.dart';
import '../providers/item_status_provider.dart';

/// Timeline of what happened to the item, newest first.
class ItemHistorySection extends StatelessWidget {
  const ItemHistorySection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final history = context.select((ItemStatusProvider p) => p.history);
    final hasMore = context.select((ItemStatusProvider p) => p.hasMoreHistory);
    final showAll = context.select((ItemStatusProvider p) => p.showAllHistory);
    if (history.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.historyTitle,
            style: textTheme.labelLarge?.copyWith(color: colors.textSecondary),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final (index, event) in history.indexed)
          _HistoryEntry(event: event, isLast: index == history.length - 1),
        if (hasMore || showAll)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: context.read<ItemStatusProvider>().toggleHistory,
              child: Text(showAll ? l10n.historyShowLess : l10n.historyShowAll),
            ),
          ),
      ],
    );
  }
}

class _HistoryEntry extends StatelessWidget {
  const _HistoryEntry({required this.event, required this.isLast});

  final ItemEvent event;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context);
    final until = event.until;
    final (icon, title, detail) = switch (event.kind) {
      ItemEventKind.created => (
        Icons.add_circle_outline,
        event.toPath == null
            ? l10n.historyCreatedNoPath
            : l10n.historyCreated(event.toPath!),
        null,
      ),
      ItemEventKind.moved => (
        Icons.drive_file_move_outline,
        l10n.historyMoved(event.toPath ?? '—'),
        event.fromPath == null ? null : l10n.historyMovedFrom(event.fromPath!),
      ),
      ItemEventKind.lent => (
        Icons.outbox_outlined,
        l10n.historyLent(event.person ?? '—'),
        until == null
            ? null
            : l10n.lentUntilDate(formatDate(until, locale: locale)),
      ),
      ItemEventKind.returned => (
        Icons.assignment_return_outlined,
        l10n.historyReturned,
        null,
      ),
      ItemEventKind.missing => (Icons.help_outline, l10n.historyMissing, null),
      ItemEventKind.found => (
        Icons.check_circle_outline,
        l10n.historyFound,
        null,
      ),
      ItemEventKind.trashed => (
        Icons.delete_outline,
        l10n.historyTrashed,
        null,
      ),
      ItemEventKind.restored => (Icons.restore, l10n.historyRestored, null),
    };
    final when = describeDay(
      event.at,
      now: DateTime.now(),
      l10n: l10n,
      locale: locale,
    );

    return Semantics(
      container: true,
      label: [title, ?detail, when].join('. '),
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Icon with a line down to the next (older) entry.
            Column(
              children: [
                Icon(icon, size: AppSpacing.iconSm, color: colors.primary),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: colors.divider,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: textTheme.bodyMedium),
                    if (detail != null)
                      Text(
                        detail,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    Text(
                      when,
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
