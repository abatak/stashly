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

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late ItemRepositoryImpl items;
  late ReminderRepositoryImpl reminders;
  late Item adapter;
  late Item charger;
  final now = DateTime.utc(2026, 1, 1, 12);

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    final locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
    );
    items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase));
    reminders = ReminderRepositoryImpl(
      ReminderLocalDataSource(appDatabase),
      clock: () => now,
    );
    final office = await locations.createLocation(name: 'Office');
    adapter = await items.createItem(
      name: 'HDMI Adapter',
      locationId: office.id,
    );
    charger = await items.createItem(name: 'Charger', locationId: office.id);
  });

  tearDown(() => appDatabase.close());

  test('creates a reminder and reads it back', () async {
    final reminder = await reminders.createReminder(
      itemId: adapter.id,
      scheduledAt: DateTime.utc(2026, 1, 2, 18),
      message: '  Take it to work  ',
    );

    expect(reminder.itemId, adapter.id);
    expect(reminder.scheduledAt, DateTime.utc(2026, 1, 2, 18));
    expect(reminder.message, 'Take it to work');
    expect(reminder.createdAt, now);
    expect(await reminders.getReminderById(reminder.id), reminder);
  });

  test('stores a blank message as no message', () async {
    final reminder = await reminders.createReminder(
      itemId: adapter.id,
      scheduledAt: DateTime.utc(2026, 1, 2),
      message: '   ',
    );

    expect(reminder.message, isNull);
  });

  test('keeps the same instant for local times', () async {
    final local = DateTime(2026, 3, 29, 18, 30);

    final reminder = await reminders.createReminder(
      itemId: adapter.id,
      scheduledAt: local,
    );
    final stored = await reminders.getReminderById(reminder.id);

    expect(stored!.scheduledAt.isAtSameMomentAs(local), isTrue);
    expect(stored.scheduledAt.toLocal().hour, 18);
  });

  test('gives every reminder its own ID, never reusing one', () async {
    final first = await reminders.createReminder(
      itemId: adapter.id,
      scheduledAt: DateTime.utc(2026, 1, 2),
    );
    await reminders.deleteReminder(first.id);
    final second = await reminders.createReminder(
      itemId: adapter.id,
      scheduledAt: DateTime.utc(2026, 1, 2),
    );

    expect(second.id, greaterThan(first.id));
  });

  test('lists an item\'s reminders soonest first', () async {
    final later = await reminders.createReminder(
      itemId: adapter.id,
      scheduledAt: DateTime.utc(2026, 1, 5),
    );
    final sooner = await reminders.createReminder(
      itemId: adapter.id,
      scheduledAt: DateTime.utc(2026, 1, 3),
    );
    await reminders.createReminder(
      itemId: charger.id,
      scheduledAt: DateTime.utc(2026, 1, 4),
    );

    expect(await reminders.getRemindersForItem(adapter.id), [sooner, later]);
    expect(await reminders.getRemindersForItem('missing'), isEmpty);
  });

  test('lists only upcoming reminders', () async {
    await reminders.createReminder(
      itemId: adapter.id,
      scheduledAt: DateTime.utc(2026, 1, 1, 8),
    );
    final upcoming = await reminders.createReminder(
      itemId: charger.id,
      scheduledAt: DateTime.utc(2026, 1, 1, 18),
    );

    expect(await reminders.getUpcomingReminders(), [upcoming]);
    expect(await reminders.countUpcomingReminders(), 1);
  });

  test('updates the time and message', () async {
    final reminder = await reminders.createReminder(
      itemId: adapter.id,
      scheduledAt: DateTime.utc(2026, 1, 2),
      message: 'Old',
    );

    final updated = await reminders.updateReminder(
      reminder.id,
      scheduledAt: DateTime.utc(2026, 1, 3, 9),
      message: null,
    );

    expect(updated.id, reminder.id);
    expect(updated.itemId, adapter.id);
    expect(updated.scheduledAt, DateTime.utc(2026, 1, 3, 9));
    expect(updated.message, isNull);
    expect(updated.createdAt, reminder.createdAt);
    expect(await reminders.getReminderById(reminder.id), updated);
  });

  test('deletes a reminder', () async {
    final reminder = await reminders.createReminder(
      itemId: adapter.id,
      scheduledAt: DateTime.utc(2026, 1, 2),
    );

    await reminders.deleteReminder(reminder.id);

    expect(await reminders.getReminderById(reminder.id), isNull);
  });

  test('reports reminders that no longer exist', () async {
    await expectLater(
      reminders.updateReminder(
        42,
        scheduledAt: DateTime.utc(2026, 1, 2),
        message: null,
      ),
      throwsA(isA<NotFoundFailure>()),
    );
    await expectLater(
      reminders.deleteReminder(42),
      throwsA(isA<NotFoundFailure>()),
    );
  });

  test('rejects reminders for items that do not exist', () async {
    await expectLater(
      reminders.createReminder(
        itemId: 'missing',
        scheduledAt: DateTime.utc(2026, 1, 2),
      ),
      throwsA(
        isA<NotFoundFailure>().having(
          (f) => f.message,
          'message',
          'This item no longer exists.',
        ),
      ),
    );
  });

  test(
    'deleting an item for good deletes its reminders and no others',
    () async {
      final adapterReminder = await reminders.createReminder(
        itemId: adapter.id,
        scheduledAt: DateTime.utc(2026, 1, 2),
      );
      final chargerReminder = await reminders.createReminder(
        itemId: charger.id,
        scheduledAt: DateTime.utc(2026, 1, 2),
      );

      await items.deleteItemPermanently(adapter.id);

      expect(await reminders.getReminderById(adapterReminder.id), isNull);
      expect(await reminders.getReminderById(chargerReminder.id), isNotNull);
    },
  );
}
