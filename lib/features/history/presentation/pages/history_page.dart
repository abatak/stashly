import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/accessibility/app_accessibility.dart';
import '../../../../core/formatting/date_formatting.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/l10n/localize_failure.dart';
import '../../../../core/layout/insets.dart';
import '../../../../core/state/reload_on_data_changes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/page_sections.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../items/domain/entities/item_activity.dart';
import '../../../items/domain/repositories/item_status_repository.dart';
import '../providers/history_provider.dart';
import '../widgets/activity_tile.dart';

/// Everything that happened to any item lately, grouped by day.
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          HistoryProvider(context.read<ItemStatusRepository>())..load(),
      child: ReloadOnDataChanges(
        onChanged: (context) => context.read<HistoryProvider>().load(),
        child: const _HistoryView(),
      ),
    );
  }
}

class _HistoryView extends StatelessWidget {
  const _HistoryView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = context.select((HistoryProvider p) => p.status);
    final entries = context.select((HistoryProvider p) => p.entries);
    final provider = context.read<HistoryProvider>();

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TabHeader(title: l10n.historyTitle),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: AnimatedSwitcher(
              duration: motionAware(context, AppSpacing.fade),
              child: KeyedSubtree(
                key: ValueKey((status, entries.isEmpty)),
                child: switch (status) {
                  HistoryStatus.loading => AccessibleProgress(
                    label: l10n.loading,
                  ),
                  HistoryStatus.error => StatusMessage(
                    icon: Icons.error_outline,
                    title: l10n.couldNotLoadActivity,
                    message: localizeMessage(l10n, provider.errorMessage),
                    actionLabel: l10n.tryAgain,
                    onAction: provider.load,
                    isError: true,
                  ),
                  HistoryStatus.ready when entries.isEmpty => StatusMessage(
                    icon: Icons.history,
                    title: l10n.noActivityYet,
                    message: l10n.noActivityYetMessage,
                  ),
                  HistoryStatus.ready => _ActivityList(entries: entries),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityList extends StatelessWidget {
  const _ActivityList({required this.entries});

  final List<ItemActivity> entries;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final now = DateTime.now();
    // A day header goes before the first event of each day.
    final rows = <Object>[];
    String? lastDay;
    for (final entry in entries) {
      final day = describeDay(
        entry.event.at,
        now: now,
        l10n: l10n,
        locale: locale,
      );
      if (day != lastDay) rows.add(day);
      lastDay = day;
      rows.add(entry);
    }

    return ListView.builder(
      padding: pageScrollPadding(context, horizontal: 0, top: AppSpacing.sm),
      itemCount: rows.length,
      itemBuilder: (context, index) => switch (rows[index]) {
        final ItemActivity activity => ActivityTile(
          key: ValueKey(activity.event.id),
          activity: activity,
          onTap: () => _openItem(context, activity.event.itemId),
        ),
        final day as String => _DayHeader(day: day),
      },
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day});

  final String day;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Semantics(
        header: true,
        child: Text(
          day,
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: AppColors.of(context).textSecondary),
        ),
      ),
    );
  }
}

Future<void> _openItem(BuildContext context, String itemId) async {
  await context.push(AppRoutes.itemPath(itemId));
  if (context.mounted) await context.read<HistoryProvider>().load();
}
