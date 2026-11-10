import 'dart:async';

import 'package:stashly/core/error/failures.dart';
import 'package:stashly/features/items/domain/repositories/item_repository.dart';
import 'package:stashly/features/locations/domain/repositories/location_repository.dart';
import 'package:stashly/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:stashly/features/reminders/domain/services/notification_service.dart';
import 'package:stashly/features/reminders/domain/services/reminder_service.dart';

const notificationFailure = NotificationFailure('Notification boom.');

/// Records notifications instead of showing them on the device.
class FakeNotificationService implements NotificationService {
  FakeNotificationService({this.permissionGranted = true, this.launchItemId});

  /// Pending notifications by ID.
  final Map<int, ReminderNotification> scheduled = {};
  final List<int> cancelled = [];
  final List<String> cancelledItems = [];

  bool permissionGranted;
  int permissionRequests = 0;

  /// When set, the next schedule or cancel call throws a failure.
  bool failNextSchedule = false;
  bool failNextCancel = false;

  String? launchItemId;
  final StreamController<String> _taps = StreamController.broadcast();

  /// Simulates the user tapping the reminder for [itemId].
  void tap(String itemId) => _taps.add(itemId);

  @override
  Future<bool> initialize() async => true;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permissionGranted;
  }

  @override
  Future<void> scheduleReminder(ReminderNotification notification) async {
    if (failNextSchedule) {
      failNextSchedule = false;
      throw notificationFailure;
    }
    scheduled[notification.id] = notification;
  }

  @override
  Future<void> cancelReminder(int id) async {
    if (failNextCancel) {
      failNextCancel = false;
      throw notificationFailure;
    }
    cancelled.add(id);
    scheduled.remove(id);
  }

  @override
  Future<void> cancelAll() async {
    cancelledAll++;
    scheduled.clear();
  }

  /// How often every notification was cancelled at once.
  int cancelledAll = 0;

  @override
  Future<void> cancelRemindersForItem(String itemId) async {
    if (failNextCancel) {
      failNextCancel = false;
      throw notificationFailure;
    }
    cancelledItems.add(itemId);
    scheduled.removeWhere((_, n) => n.itemId == itemId);
  }

  @override
  Stream<String> get openedItemIds => _taps.stream;

  @override
  Future<String?> takeLaunchItemId() async {
    final id = launchItemId;
    launchItemId = null;
    return id;
  }
}

/// Reminders with a fixed "now" of 2026-01-01 12:00 UTC unless given.
ReminderService createReminderService(
  ReminderRepository reminders,
  ItemRepository items,
  LocationRepository locations,
  NotificationService notifications, {
  DateTime Function()? clock,
}) => ReminderService(
  reminders,
  items,
  locations,
  notifications,
  clock: clock ?? () => DateTime.utc(2026, 1, 1, 12),
);
