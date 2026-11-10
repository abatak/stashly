import 'dart:developer' as developer;

import '../../../../core/database/record_metadata.dart';
import '../../../../core/error/failures.dart';
import '../../../items/domain/entities/item.dart';
import '../../../items/domain/repositories/item_repository.dart';
import '../../../locations/domain/entities/location.dart';
import '../../../locations/domain/location_path_format.dart';
import '../../../locations/domain/repositories/location_repository.dart';
import '../entities/reminder.dart';
import '../repositories/reminder_repository.dart';
import 'notification_service.dart';

class ReminderCopy {
  const ReminderCopy({
    required this.title,
    required this.rememberItem,
    required this.itemLine,
    required this.locationLine,
  });

  final String title;
  final String Function(String name) rememberItem;
  final String Function(String name) itemLine;
  final String Function(String path) locationLine;

  static ReminderCopy get english => ReminderCopy(
    title: ReminderService.notificationTitle,
    rememberItem: (name) => 'Remember: $name',
    itemLine: (name) => 'Item: $name',
    locationLine: (path) => 'Location: $path',
  );
}

/// Keeps stored reminders and their device notifications in step.
///
/// Every change is written to the database and then to the notification
/// system; if the second step fails, the first is undone so the two never
/// disagree.
class ReminderService {
  ReminderService(
    this._reminders,
    this._items,
    this._locations,
    this._notifications, {
    this._clock = systemClock,
    ReminderCopy? copy,
  }) : copy = copy ?? ReminderCopy.english;

  final ReminderRepository _reminders;
  final ItemRepository _items;
  final LocationRepository _locations;
  final NotificationService _notifications;
  final Clock _clock;
  ReminderCopy copy;

  static const String notificationTitle = 'Stashly Reminder';
  static const String _logName = 'ReminderService';

  /// The item's next reminder, or its latest one if all have passed.
  Future<Reminder?> getReminderForItem(String itemId) async =>
      (await _reminders.getRemindersForItem(itemId)).firstOrNull;

  Future<Reminder> createReminder({
    required String itemId,
    required DateTime scheduledAt,
    String? message,
  }) async {
    _requireFuture(scheduledAt);
    final subject = await _subject(itemId);
    await _requirePermission();

    final reminder = await _reminders.createReminder(
      itemId: itemId,
      scheduledAt: scheduledAt,
      message: message,
    );
    try {
      await _notifications.scheduleReminder(_notification(reminder, subject));
    } on Failure {
      await _bestEffort(() => _reminders.deleteReminder(reminder.id));
      rethrow;
    }
    return reminder;
  }

  Future<Reminder> updateReminder(
    Reminder existing, {
    required DateTime scheduledAt,
    String? message,
  }) async {
    _requireFuture(scheduledAt);
    final subject = await _subject(existing.itemId);
    await _requirePermission();

    final updated = await _reminders.updateReminder(
      existing.id,
      scheduledAt: scheduledAt,
      message: message,
    );
    try {
      await _notifications.cancelReminder(existing.id);
      await _notifications.scheduleReminder(_notification(updated, subject));
    } on Failure {
      await _bestEffort(() async {
        await _reminders.updateReminder(
          existing.id,
          scheduledAt: existing.scheduledAt,
          message: existing.message,
        );
        if (_isFuture(existing.scheduledAt)) {
          await _notifications.scheduleReminder(
            _notification(existing, subject),
          );
        }
      });
      rethrow;
    }
    return updated;
  }

  /// Cancels the notification first, so a reminder is never removed while
  /// its notification could still appear.
  Future<void> deleteReminder(Reminder reminder) async {
    await _notifications.cancelReminder(reminder.id);
    try {
      await _reminders.deleteReminder(reminder.id);
    } on NotFoundFailure {
      return;
    } on Failure {
      if (_isFuture(reminder.scheduledAt)) {
        await _bestEffort(() async {
          final subject = await _subject(reminder.itemId);
          await _notifications.scheduleReminder(
            _notification(reminder, subject),
          );
        });
      }
      rethrow;
    }
  }

  /// Call after deleting an item or moving it to the trash. Reminder rows
  /// of a trashed item are kept so [rescheduleForItem] can bring them back.
  Future<void> cancelNotificationsForItem(String itemId) =>
      _bestEffort(() => _notifications.cancelRemindersForItem(itemId));

  /// Replaces every scheduled notification with the upcoming reminders of
  /// active items, for example after a backup was restored. Best effort.
  Future<void> rescheduleAll() => _bestEffort(() async {
    await _notifications.cancelAll();
    final upcoming = await _reminders.getUpcomingReminders();
    for (final itemId in {for (final r in upcoming) r.itemId}) {
      final item = await _items.getItemById(itemId);
      if (item == null || item.isTrashed) continue;
      await rescheduleForItem(itemId);
    }
  });

  /// Schedules the item's future reminders again, for example after it was
  /// restored from the trash. Best effort: the restore itself already
  /// succeeded, so a notification problem is only logged.
  Future<void> rescheduleForItem(String itemId) => _bestEffort(() async {
    final reminders = await _reminders.getRemindersForItem(itemId);
    final upcoming = reminders.where((r) => _isFuture(r.scheduledAt));
    if (upcoming.isEmpty) return;
    final subject = await _subject(itemId);
    for (final reminder in upcoming) {
      await _notifications.scheduleReminder(_notification(reminder, subject));
    }
  });

  void _requireFuture(DateTime scheduledAt) {
    if (!_isFuture(scheduledAt)) {
      throw const ValidationFailure('Choose a time in the future.');
    }
  }

  bool _isFuture(DateTime time) => time.isAfter(_clock());

  Future<void> _requirePermission() async {
    if (!await _notifications.requestPermission()) {
      throw const PermissionFailure(
        'Notifications are disabled. Enable notifications in Settings to '
        'receive reminders.',
      );
    }
  }

  Future<({Item item, List<Location> path})> _subject(String itemId) async {
    final item = await _items.getItemById(itemId);
    if (item == null) {
      throw const NotFoundFailure('This item no longer exists.');
    }
    return (
      item: item,
      path: await _locations.getLocationPath(item.locationId),
    );
  }

  ReminderNotification _notification(
    Reminder reminder,
    ({Item item, List<Location> path}) subject,
  ) {
    final message = reminder.message;
    final name = subject.item.name;
    return ReminderNotification(
      id: reminder.id,
      scheduledAt: reminder.scheduledAt,
      title: copy.title,
      body: [
        message ?? copy.rememberItem(name),
        if (message != null) copy.itemLine(name),
        if (subject.path.isNotEmpty)
          copy.locationLine(formatLocationPath(subject.path)),
      ].join('\n'),
      itemId: reminder.itemId,
    );
  }

  /// For undo and cleanup steps: the original error matters more, so a
  /// failure here is only logged.
  Future<void> _bestEffort(Future<void> Function() step) async {
    try {
      await step();
    } on Failure catch (failure) {
      developer.log(
        'Reminder cleanup step failed (${failure.runtimeType})',
        name: _logName,
      );
    }
  }
}
