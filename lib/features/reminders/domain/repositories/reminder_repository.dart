import '../entities/reminder.dart';

/// Persistence contract for reminders. It only stores them; notifications
/// are scheduled separately.
///
/// Methods throw a failure (not found or database) when the operation
/// cannot be completed.
abstract interface class ReminderRepository {
  Future<Reminder> createReminder({
    required String itemId,
    required DateTime scheduledAt,
    String? message,
  });

  Future<Reminder?> getReminderById(int id);

  /// Soonest first.
  Future<List<Reminder>> getRemindersForItem(String itemId);

  /// Reminders that have not fired yet, soonest first.
  Future<List<Reminder>> getUpcomingReminders();

  Future<int> countUpcomingReminders();

  Future<Reminder> updateReminder(
    int id, {
    required DateTime scheduledAt,
    required String? message,
  });

  Future<void> deleteReminder(int id);
}
