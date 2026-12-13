import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/errors/localize_failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/confirm_delete_dialog.dart';
import '../../../../core/widgets/feedback_messages.dart';
import '../providers/item_reminder_provider.dart';
import 'reminder_editor.dart';
import '../../../../core/utils/load_status.dart';

/// The item's reminder with actions to add, edit or remove it.
class ItemReminderSection extends StatelessWidget {
  const ItemReminderSection({required this.enabled, super.key});

  /// False while the item itself is being changed.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.read<ItemReminderProvider>();
    final status = context.select((ItemReminderProvider p) => p.status);
    final reminder = context.select((ItemReminderProvider p) => p.reminder);
    final isBusy = context.select((ItemReminderProvider p) => p.isBusy);
    final canAct = enabled && !isBusy && status == LoadStatus.ready;
    final textTheme = Theme.of(context).textTheme;

    final String value;
    final List<Widget> actions;
    switch (status) {
      case LoadStatus.loading:
        value = l10n.loadingEllipsis;
        actions = const [];
      case LoadStatus.error:
        value = provider.errorMessage == null
            ? l10n.couldNotLoadReminder
            : localizeMessage(l10n, provider.errorMessage);
        actions = [
          TextButton(onPressed: provider.load, child: Text(l10n.tryAgain)),
        ];
      case LoadStatus.ready when reminder == null:
        value = l10n.noReminder;
        actions = [
          TextButton.icon(
            onPressed: canAct ? () => _editReminder(context) : null,
            icon: const Icon(Icons.add_alert_outlined),
            label: Text(l10n.addReminder),
          ),
        ];
      case LoadStatus.ready:
        final time = describeReminderTime(context, reminder!.scheduledAt);
        value = reminder.scheduledAt.isAfter(DateTime.now())
            ? time
            : l10n.reminderPassed(time);
        actions = [
          TextButton.icon(
            onPressed: canAct ? () => _editReminder(context) : null,
            icon: const Icon(Icons.edit_calendar_outlined),
            label: Text(l10n.editReminder),
          ),
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.of(context).error,
            ),
            onPressed: canAct ? () => _removeReminder(context) : null,
            icon: const Icon(Icons.notifications_off_outlined),
            label: Text(l10n.deleteReminder),
          ),
        ];
    }
    final message = reminder?.message;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: message == null
              ? l10n.reminderSemantics(value)
              : l10n.reminderSemanticsWithMessage(value, message),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Text(
                  l10n.reminder,
                  style: textTheme.labelLarge?.copyWith(
                    color: AppColors.of(context).textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              ExcludeSemantics(child: Text(value, style: textTheme.bodyLarge)),
              if (message != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: ExcludeSemantics(
                    child: Text(
                      message,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.of(context).textSecondary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (actions.isNotEmpty) Wrap(spacing: AppSpacing.sm, children: actions),
      ],
    );
  }
}

Future<void> _editReminder(BuildContext context) async {
  final l10n = context.l10n;
  final provider = context.read<ItemReminderProvider>();
  final messenger = ScaffoldMessenger.of(context);

  final draft = await showReminderEditor(context, existing: provider.reminder);
  if (draft == null || !context.mounted) return;

  final error = await provider.save(
    scheduledAt: draft.scheduledAt,
    message: draft.message,
  );
  if (!context.mounted) return;
  messenger.showMessage(
    error != null
        ? localizeMessage(l10n, error)
        : l10n.reminderSetFor(describeReminderTime(context, draft.scheduledAt)),
  );
}

Future<void> _removeReminder(BuildContext context) async {
  final l10n = context.l10n;
  final provider = context.read<ItemReminderProvider>();
  final messenger = ScaffoldMessenger.of(context);

  final confirmed = await showConfirmDeleteDialog(
    context,
    title: l10n.removeReminderTitle,
    message: l10n.removeReminderMessage,
    confirmLabel: l10n.remove,
  );
  if (!confirmed) return;

  final error = await provider.remove();
  messenger.showMessage(
    error != null ? localizeMessage(l10n, error) : l10n.reminderRemoved,
  );
}
