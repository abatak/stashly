/// What the device should show for a reminder, and when.
class ReminderNotification {
  const ReminderNotification({
    required this.id,
    required this.scheduledAt,
    required this.title,
    required this.body,
    required this.itemId,
  });

  final int id;
  final DateTime scheduledAt;
  final String title;
  final String body;

  /// Returned when the notification is tapped, so the item can be opened.
  final String itemId;
}

/// The device's local notification system, independent of any plugin.
///
/// Methods other than [initialize] and [takeLaunchItemId] throw a
/// failure when notifications cannot be used.
abstract interface class NotificationService {
  /// Prepares notifications once; later calls reuse the first result.
  /// Never throws; returns false when notifications are unavailable.
  Future<bool> initialize();

  /// Whether notifications may be shown. Asks the user only while the
  /// permission is undecided; after a denial the OS shows no prompt.
  Future<bool> requestPermission();

  /// Schedules [notification], replacing any pending one with its ID.
  Future<void> scheduleReminder(ReminderNotification notification);

  /// Cancels every pending reminder notification, for example before the
  /// reminders of a restored backup are scheduled.
  Future<void> cancelAll();

  Future<void> cancelReminder(int id);

  /// Cancels every pending notification for [itemId].
  Future<void> cancelRemindersForItem(String itemId);

  /// Item IDs of reminders the user taps while the app is running.
  Stream<String> get openedItemIds;

  /// The item ID of the reminder that launched the app, if any. Only the
  /// first call returns it.
  Future<String?> takeLaunchItemId();
}
