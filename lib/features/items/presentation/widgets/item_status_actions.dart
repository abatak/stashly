import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/errors/localize_failure.dart';
import '../../../../core/widgets/adaptive_dialog_action.dart';
import '../../../../core/widgets/feedback_messages.dart';
import '../../../locations/presentation/widgets/location_picker_sheet.dart';
import '../../../reminders/presentation/providers/item_reminder_provider.dart';
import '../../data/models/item.dart';
import '../providers/item_details_provider.dart';
import '../providers/item_status_provider.dart';
import 'lend_sheet.dart';

/// Reminders for a due date go off in the morning of that day.
const int _reminderHour = 9;

Future<void> lendItem(BuildContext context, Item item) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final status = context.read<ItemStatusProvider>();
  final reminders = context.read<ItemReminderProvider>();

  final draft = await showLendSheet(context, name: item.name);
  if (draft == null) return;
  final until = draft.until;
  final error = await status.lend(to: draft.person, until: until?.toUtc());
  if (error != null) {
    messenger.showMessage(localizeMessage(l10n, error));
    return;
  }
  messenger.showMessage(l10n.statusLentMessage(item.name, draft.person));

  if (draft.remind && until != null) {
    var at = DateTime(until.year, until.month, until.day, _reminderHour);
    if (!at.isAfter(DateTime.now())) {
      at = DateTime.now().add(const Duration(hours: 1));
    }
    final reminderError = await reminders.save(
      scheduledAt: at,
      message: l10n.lendReminderMessage(item.name, draft.person),
    );
    if (reminderError != null) {
      messenger.showMessage(localizeMessage(l10n, reminderError));
    }
  }
}

Future<void> markReturned(BuildContext context, Item item) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final error = await context.read<ItemStatusProvider>().markReturned();
  messenger.showMessage(
    error == null
        ? l10n.statusReturnedMessage(item.name)
        : localizeMessage(l10n, error),
  );
}

Future<void> markMissing(BuildContext context, Item item) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final error = await context.read<ItemStatusProvider>().markMissing();
  messenger.showMessage(
    error == null
        ? l10n.statusMissingMessage(item.name)
        : localizeMessage(l10n, error),
  );
}

/// Asks whether the item was where it belongs or somewhere else; the
/// second choice moves it in the same step.
Future<void> markFound(BuildContext context, Item item) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final status = context.read<ItemStatusProvider>();
  final details = context.read<ItemDetailsProvider>();

  final elsewhere = await showAdaptiveDialog<bool>(
    context: context,
    builder: (context) => AlertDialog.adaptive(
      title: Text(l10n.foundWhereTitle),
      actions: [
        AdaptiveDialogAction(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.foundElsewhere),
        ),
        AdaptiveDialogAction(
          isDefault: true,
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.foundSamePlace),
        ),
      ],
    ),
  );
  if (elsewhere == null || !context.mounted) return;

  String? moveTo;
  if (elsewhere) {
    final path = await showLocationPicker(
      context,
      initialLocationId: item.locationId,
    );
    if (path == null) return;
    moveTo = path.last.id == item.locationId ? null : path.last.id;
  }
  final error = await status.markFound(movedToLocationId: moveTo);
  if (error == null && moveTo != null) await details.load();
  messenger.showMessage(
    error == null
        ? l10n.statusFoundMessage(item.name)
        : localizeMessage(l10n, error),
  );
}
