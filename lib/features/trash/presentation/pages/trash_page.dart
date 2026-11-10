import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/accessibility/app_accessibility.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/l10n/localize_failure.dart';
import '../../../../core/layout/insets.dart';
import '../../../../core/state/data_changes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/confirm_delete_dialog.dart';
import '../../../../core/widgets/feedback_messages.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../items/domain/repositories/item_repository.dart';
import '../../../locations/domain/repositories/location_repository.dart';
import '../../../reminders/domain/services/reminder_service.dart';
import '../providers/trash_provider.dart';
import '../widgets/trashed_item_tile.dart';

/// Deleted items, restorable for 30 days.
class TrashPage extends StatelessWidget {
  const TrashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => TrashProvider(
        context.read<ItemRepository>(),
        context.read<LocationRepository>(),
        context.read<ReminderService>(),
      )..load(),
      child: const _TrashView(),
    );
  }
}

class _TrashView extends StatelessWidget {
  const _TrashView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = context.select((TrashProvider p) => p.status);
    final trashed = context.select((TrashProvider p) => p.trashed);
    final isBusy = context.select((TrashProvider p) => p.isBusy);
    final provider = context.read<TrashProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.trash),
        actions: [
          if (trashed.isNotEmpty)
            IconButton(
              tooltip: l10n.emptyTrash,
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: isBusy ? null : () => _emptyTrash(context),
            ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: motionAware(context, AppSpacing.fade),
        child: KeyedSubtree(
          key: ValueKey((status, trashed.isEmpty)),
          child: switch (status) {
            TrashStatus.loading => AccessibleProgress(label: l10n.loading),
            TrashStatus.error => StatusMessage(
              icon: Icons.error_outline,
              title: l10n.couldNotLoadTrash,
              message: localizeMessage(l10n, provider.errorMessage),
              actionLabel: l10n.tryAgain,
              onAction: provider.load,
              isError: true,
            ),
            TrashStatus.ready when trashed.isEmpty => StatusMessage(
              icon: Icons.delete_outline,
              title: l10n.trashEmptyTitle,
              message: l10n.trashEmptyMessage,
            ),
            TrashStatus.ready => ListView.builder(
              padding: pageScrollPadding(
                context,
                horizontal: 0,
                top: AppSpacing.sm,
              ),
              itemCount: trashed.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) return const _TrashInfo();
                final entry = trashed[index - 1];
                return TrashedItemTile(
                  key: ValueKey(entry.item.id),
                  entry: entry,
                  enabled: !isBusy,
                  onRestore: () => _restore(context, entry),
                  onDeleteForever: () => _deleteForever(context, entry),
                );
              },
            ),
          },
        ),
      ),
    );
  }
}

class _TrashInfo extends StatelessWidget {
  const _TrashInfo();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            size: AppSpacing.iconSm,
            color: colors.textSecondary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              context.l10n.trashInfo,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _restore(BuildContext context, TrashedItem entry) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final changes = context.read<DataChanges>();
  final error = await context.read<TrashProvider>().restore(entry.item.id);
  if (error == null) changes.changed();
  messenger.showMessage(
    error == null
        ? l10n.restoredNamed(entry.item.name)
        : localizeMessage(l10n, error),
  );
}

Future<void> _deleteForever(BuildContext context, TrashedItem entry) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final provider = context.read<TrashProvider>();
  final confirmed = await showConfirmDeleteDialog(
    context,
    title: l10n.deleteForeverTitle(entry.item.name),
    message: l10n.deleteForeverMessage,
    confirmLabel: l10n.deleteForever,
  );
  if (!confirmed) return;
  final error = await provider.deleteForever(entry.item.id);
  messenger.showMessage(
    error == null
        ? l10n.deletedForeverNamed(entry.item.name)
        : localizeMessage(l10n, error),
  );
}

Future<void> _emptyTrash(BuildContext context) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final provider = context.read<TrashProvider>();
  final confirmed = await showConfirmDeleteDialog(
    context,
    title: l10n.emptyTrashTitle,
    message: l10n.emptyTrashMessage(provider.trashed.length),
    confirmLabel: l10n.emptyTrash,
  );
  if (!confirmed) return;
  final error = await provider.emptyTrash();
  messenger.showMessage(
    error == null ? l10n.trashEmptied : localizeMessage(l10n, error),
  );
}
