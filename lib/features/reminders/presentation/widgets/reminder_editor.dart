import 'package:flutter/material.dart';

import '../../../../core/extensions/date_time_extensions.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../data/models/reminder.dart';

/// What the user chose in [showReminderEditor].
class ReminderDraft {
  const ReminderDraft({required this.scheduledAt, required this.message});

  /// In the device's local time.
  final DateTime scheduledAt;
  final String? message;
}

/// Picks a date, then a time, then confirms with an optional message.
/// Resolves to null if the user cancels at any step.
Future<ReminderDraft?> showReminderEditor(
  BuildContext context, {
  Reminder? existing,
}) async {
  final now = DateTime.now();
  final today = DateUtils.dateOnly(now);
  final previous = existing?.scheduledAt.toLocal();
  final initialDate = previous == null || previous.isBefore(today)
      ? today.add(const Duration(days: 1))
      : DateUtils.dateOnly(previous);

  final date = await showDatePicker(
    context: context,
    helpText: context.l10n.remindMeOn,
    initialDate: initialDate,
    firstDate: today,
    lastDate: DateTime(now.year + 5, now.month, now.day),
  );
  if (date == null || !context.mounted) return null;

  final time = await showTimePicker(
    context: context,
    helpText: context.l10n.remindMeAt,
    initialTime: previous == null
        ? _suggestedTime(date)
        : TimeOfDay.fromDateTime(previous),
  );
  if (time == null || !context.mounted) return null;

  final scheduledAt = DateTime(
    date.year,
    date.month,
    date.day,
    time.hour,
    time.minute,
  );
  if (!scheduledAt.isAfter(DateTime.now())) {
    await _showPastTimeMessage(context);
    return null;
  }

  return showDialog<ReminderDraft>(
    context: context,
    builder: (context) => _ConfirmReminderDialog(
      scheduledAt: scheduledAt,
      initialMessage: existing?.message,
    ),
  );
}

TimeOfDay _suggestedTime(DateTime date) {
  final now = DateTime.now();
  if (!DateUtils.isSameDay(date, now)) return _defaultTime;
  final later = now.add(const Duration(hours: 1));
  if (!DateUtils.isSameDay(later, now)) return _defaultTime;
  return TimeOfDay(hour: later.hour, minute: later.minute);
}

Future<void> _showPastTimeMessage(BuildContext context) {
  final l10n = context.l10n;
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.chooseTimeInFuture),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.ok),
        ),
      ],
    ),
  );
}

const _defaultTime = TimeOfDay(hour: 9, minute: 0);

/// For example "Tomorrow, 18:00", using the device's time format.
String describeReminderTime(BuildContext context, DateTime scheduledAt) {
  final l10n = context.l10n;
  final locale = Localizations.localeOf(context);
  final local = scheduledAt.toLocal();
  final time = MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay.fromDateTime(local),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return '${local.toDayLabel(now: DateTime.now(), l10n: l10n, locale: locale)}, $time';
}

class _ConfirmReminderDialog extends StatefulWidget {
  const _ConfirmReminderDialog({
    required this.scheduledAt,
    required this.initialMessage,
  });

  final DateTime scheduledAt;
  final String? initialMessage;

  @override
  State<_ConfirmReminderDialog> createState() => _ConfirmReminderDialogState();
}

class _ConfirmReminderDialogState extends State<_ConfirmReminderDialog> {
  late final TextEditingController _message = TextEditingController(
    text: widget.initialMessage,
  );

  static const int _maxMessageLength = 120;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  void _confirm() => Navigator.of(
    context,
  ).pop(ReminderDraft(scheduledAt: widget.scheduledAt, message: _message.text));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(describeReminderTime(context, widget.scheduledAt)),
      content: TextField(
        controller: _message,
        maxLength: _maxMessageLength,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: l10n.messageOptional,
          hintText: l10n.reminderMessageHint,
        ),
        onSubmitted: (_) => _confirm(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _confirm, child: Text(l10n.saveReminder)),
      ],
    );
  }
}
