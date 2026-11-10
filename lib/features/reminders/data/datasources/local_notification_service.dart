import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../../core/error/failures.dart';
import '../../domain/services/notification_service.dart';

/// [NotificationService] backed by `flutter_local_notifications`. Create one
/// instance for the whole app.
class LocalNotificationService implements NotificationService {
  LocalNotificationService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  final StreamController<String> _openedItemIds = StreamController.broadcast();
  Future<bool>? _initialization;
  bool _launchChecked = false;

  static const String _logName = 'Notifications';
  static const String _channelId = 'reminders';
  String channelName = 'Reminders';
  String channelDescription = 'Reminders you set for your items.';

  @override
  Stream<String> get openedItemIds => _openedItemIds.stream;

  @override
  Future<bool> initialize() => _initialization ??= _initialize();

  Future<bool> _initialize() async {
    try {
      final initialized = await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          // Permission is requested when the first reminder is created.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (response) {
          final itemId = _itemIdOf(response);
          if (itemId != null) _openedItemIds.add(itemId);
        },
      );
      return initialized ?? false;
    } on Object catch (error) {
      // Any plugin error must leave the rest of the app usable.
      developer.log(
        'Notifications unavailable (${error.runtimeType})',
        name: _logName,
      );
      return false;
    }
  }

  @override
  Future<bool> requestPermission() => _guard('request permission', () async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      if (await android.areNotificationsEnabled() ?? false) return true;
      return await android.requestNotificationsPermission() ?? false;
    }

    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      if ((await ios.checkPermissions())?.isEnabled ?? false) return true;
      return await ios.requestPermissions(alert: true, sound: true) ?? false;
    }
    return false;
  });

  @override
  Future<void> scheduleReminder(ReminderNotification notification) =>
      _guard('schedule', () async {
        await _plugin.zonedSchedule(
          id: notification.id,
          title: notification.title,
          body: notification.body,
          // A one-off reminder is a fixed instant, so UTC needs no time zone
          // database and still fires at the local time the user picked.
          scheduledDate: tz.TZDateTime.from(
            notification.scheduledAt.toUtc(),
            tz.UTC,
          ),
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              channelName,
              channelDescription: channelDescription,
              importance: Importance.high,
              priority: Priority.high,
              styleInformation: BigTextStyleInformation(notification.body),
            ),
            iOS: const DarwinNotificationDetails(),
          ),
          // Exact alarms need an extra permission that Android 14 denies by
          // default; the OS may deliver an inexact reminder a little late.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: notification.itemId,
        );
      });

  @override
  Future<void> cancelReminder(int id) =>
      _guard('cancel', () => _plugin.cancel(id: id));

  @override
  Future<void> cancelAll() =>
      _guard('cancel all', () => _plugin.cancelAllPendingNotifications());

  @override
  Future<void> cancelRemindersForItem(String itemId) =>
      _guard('cancel for item', () async {
        final pending = await _plugin.pendingNotificationRequests();
        for (final request in pending) {
          if (request.payload == itemId) await _plugin.cancel(id: request.id);
        }
      });

  @override
  Future<String?> takeLaunchItemId() async {
    if (_launchChecked || !await initialize()) return null;
    _launchChecked = true;
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (!(details?.didNotificationLaunchApp ?? false)) return null;
      return _itemIdOf(details?.notificationResponse);
    } on PlatformException catch (error) {
      developer.log('Launch details failed (${error.code})', name: _logName);
      return null;
    }
  }

  static String? _itemIdOf(NotificationResponse? response) {
    final payload = response?.payload;
    return payload == null || payload.isEmpty ? null : payload;
  }

  Future<T> _guard<T>(String action, Future<T> Function() body) async {
    if (!await initialize()) {
      throw const NotificationFailure(
        'Reminders aren’t available on this device right now.',
      );
    }
    try {
      return await body();
    } on PlatformException catch (error) {
      developer.log('Could not $action (${error.code})', name: _logName);
    } on ArgumentError {
      developer.log('Could not $action (invalid request)', name: _logName);
    }
    throw const NotificationFailure(
      'Stashly could not update the reminder notification. Try again.',
    );
  }
}
