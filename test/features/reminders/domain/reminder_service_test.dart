import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/error/failures.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/domain/entities/item.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/reminders/data/datasources/reminder_local_data_source.dart';
import 'package:stashly/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:stashly/features/reminders/domain/entities/reminder.dart';
import 'package:stashly/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:stashly/features/reminders/domain/services/reminder_service.dart';

import '../../../helpers/failing_repositories.dart';
import '../../../helpers/fake_notifications.dart';
import '../../../helpers/test_database.dart';

/// The real repository, with writes that can be made to fail.
class _FlakyReminderRepository implements ReminderRepository {
  _FlakyReminderRepository(this._inner);

  final ReminderRepository _inner;
  bool failWrites = false;

  Future<void> _check() async {
    if (failWrites) throw testFailure;
  }

  @override
  Future<Reminder> createReminder({
    required String itemId,
    required DateTime scheduledAt,
    String? message,
  }) async {
    await _check();
    return _inner.createReminder(
      itemId: itemId,
      scheduledAt: scheduledAt,
      message: message,
    );
  }

  @override
  Future<Reminder?> getReminderById(int id) => _inner.getReminderById(id);

  @override
  Future<List<Reminder>> getRemindersForItem(String itemId) =>
      _inner.getRemindersForItem(itemId);

  @override
  Future<List<Reminder>> getUpcomingReminders() =>
      _inner.getUpcomingReminders();

  @override
  Future<Reminder> updateReminder(
    int id, {
    required DateTime scheduledAt,
    required String? message,
  }) async {
    await _check();
    return _inner.updateReminder(
      id,
      scheduledAt: scheduledAt,
      message: message,
    );
  }

  @override
  Future<void> deleteReminder(int id) async {
    await _check();
    return _inner.deleteReminder(id);
  }

  @override
  Future<int> countUpcomingReminders() => _inner.countUpcomingReminders();
}

void main() {
  late AppDatabase appDatabase;
  late ItemRepositoryImpl items;
  late _FlakyReminderRepository reminders;
  late FakeNotificationService notifications;
  late ReminderService service;
  late Item adapter;
  final tomorrow = DateTime.utc(2026, 1, 2, 18);
  final dayAfter = DateTime.utc(2026, 1, 3, 9);

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    final locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
    );
    items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase));
    reminders = _FlakyReminderRepository(
      ReminderRepositoryImpl(ReminderLocalDataSource(appDatabase)),
    );
    notifications = FakeNotificationService();
    service = createReminderService(reminders, items, locations, notifications);

    final home = await locations.createLocation(name: 'Home');
    final office = await locations.createLocation(
      name: 'Office',
      parentId: home.id,
    );
    final desk = await locations.createLocation(
      name: 'Desk',
      parentId: office.id,
    );
    final drawer = await locations.createLocation(
      name: 'Drawer 2',
      parentId: desk.id,
    );
    adapter = await items.createItem(
      name: 'HDMI Adapter',
      locationId: drawer.id,
    );
  });

  tearDown(() => appDatabase.close());

  Future<Reminder> create({String? message}) => service.createReminder(
    itemId: adapter.id,
    scheduledAt: tomorrow,
    message: message,
  );

  group('creating', () {
    test('stores the reminder and schedules its notification', () async {
      final reminder = await create();

      expect(await service.getReminderForItem(adapter.id), reminder);
      final notification = notifications.scheduled[reminder.id]!;
      expect(notification.scheduledAt, tomorrow);
      expect(notification.itemId, adapter.id);
      expect(notification.title, 'Stashly Reminder');
      expect(
        notification.body,
        'Remember: HDMI Adapter\nLocation: Home → Office → Desk → Drawer 2',
      );
    });

    test('uses a custom message and still names the item', () async {
      final reminder = await create(message: 'Take it to the office');

      expect(
        notifications.scheduled[reminder.id]!.body,
        'Take it to the office\nItem: HDMI Adapter\n'
        'Location: Home → Office → Desk → Drawer 2',
      );
    });

    test('rejects times that are not in the future', () async {
      for (final time in [
        DateTime.utc(2026, 1, 1, 12),
        DateTime.utc(2025, 12, 31),
      ]) {
        await expectLater(
          service.createReminder(itemId: adapter.id, scheduledAt: time),
          throwsA(
            isA<ValidationFailure>().having(
              (f) => f.message,
              'message',
              'Choose a time in the future.',
            ),
          ),
        );
      }
      expect(await reminders.getRemindersForItem(adapter.id), isEmpty);
      expect(notifications.permissionRequests, 0);
    });

    test('rejects items that no longer exist', () async {
      await expectLater(
        service.createReminder(itemId: 'missing', scheduledAt: tomorrow),
        throwsA(isA<NotFoundFailure>()),
      );
      expect(notifications.scheduled, isEmpty);
    });

    test('asks for permission and explains when it is denied', () async {
      notifications.permissionGranted = false;

      await expectLater(
        create(),
        throwsA(
          isA<PermissionFailure>().having(
            (f) => f.message,
            'message',
            'Notifications are disabled. Enable notifications in Settings to '
                'receive reminders.',
          ),
        ),
      );
      expect(notifications.permissionRequests, 1);
      expect(await reminders.getRemindersForItem(adapter.id), isEmpty);
    });

    test('keeps nothing when the notification cannot be scheduled', () async {
      notifications.failNextSchedule = true;

      await expectLater(create(), throwsA(notificationFailure));

      expect(await reminders.getRemindersForItem(adapter.id), isEmpty);
    });

    test('schedules nothing when the reminder cannot be saved', () async {
      reminders.failWrites = true;

      await expectLater(create(), throwsA(testFailure));

      expect(notifications.scheduled, isEmpty);
    });
  });

  group('editing', () {
    test('replaces the old notification with the new time', () async {
      final original = await create();

      final updated = await service.updateReminder(
        original,
        scheduledAt: dayAfter,
        message: 'New message',
      );

      expect(updated.id, original.id);
      expect(notifications.cancelled, [original.id]);
      final notification = notifications.scheduled[original.id]!;
      expect(notification.scheduledAt, dayAfter);
      expect(notification.body, startsWith('New message\n'));
      expect(await service.getReminderForItem(adapter.id), updated);
    });

    test('keeps the old reminder when rescheduling fails', () async {
      final original = await create(message: 'Old');
      notifications.failNextSchedule = true;

      await expectLater(
        service.updateReminder(original, scheduledAt: dayAfter, message: null),
        throwsA(notificationFailure),
      );

      expect(await service.getReminderForItem(adapter.id), original);
      expect(notifications.scheduled[original.id]!.scheduledAt, tomorrow);
    });

    test('keeps the old reminder when saving fails', () async {
      final original = await create();
      reminders.failWrites = true;

      await expectLater(
        service.updateReminder(original, scheduledAt: dayAfter, message: null),
        throwsA(testFailure),
      );

      expect(notifications.cancelled, isEmpty);
      expect(notifications.scheduled[original.id]!.scheduledAt, tomorrow);
    });

    test('rejects a past time and changes nothing', () async {
      final original = await create();

      await expectLater(
        service.updateReminder(
          original,
          scheduledAt: DateTime.utc(2026, 1, 1, 11),
          message: null,
        ),
        throwsA(isA<ValidationFailure>()),
      );

      expect(await service.getReminderForItem(adapter.id), original);
      expect(notifications.cancelled, isEmpty);
    });
  });

  group('removing', () {
    test('cancels the notification and deletes the reminder', () async {
      final reminder = await create();

      await service.deleteReminder(reminder);

      expect(notifications.cancelled, [reminder.id]);
      expect(notifications.scheduled, isEmpty);
      expect(await service.getReminderForItem(adapter.id), isNull);
    });

    test(
      'keeps the reminder when the notification cannot be cancelled',
      () async {
        final reminder = await create();
        notifications.failNextCancel = true;

        await expectLater(
          service.deleteReminder(reminder),
          throwsA(notificationFailure),
        );

        expect(await service.getReminderForItem(adapter.id), reminder);
      },
    );

    test('reschedules the notification when deleting fails', () async {
      final reminder = await create();
      reminders.failWrites = true;

      await expectLater(service.deleteReminder(reminder), throwsA(testFailure));

      expect(notifications.scheduled.keys, [reminder.id]);
    });

    test('treats an already removed reminder as removed', () async {
      final reminder = await create();
      await reminders.deleteReminder(reminder.id);

      await service.deleteReminder(reminder);

      expect(notifications.cancelled, [reminder.id]);
    });
  });

  test('cancels an item\'s notifications without failing', () async {
    await create();
    notifications.failNextCancel = true;
    await service.cancelNotificationsForItem(adapter.id);
    expect(notifications.scheduled, isNotEmpty);

    await service.cancelNotificationsForItem(adapter.id);

    expect(notifications.cancelledItems, [adapter.id]);
    expect(notifications.scheduled, isEmpty);
  });
}
