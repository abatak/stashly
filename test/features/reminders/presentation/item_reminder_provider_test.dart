import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/data/models/item.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/reminders/data/datasources/reminder_local_data_source.dart';
import 'package:stashly/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:stashly/features/reminders/data/repositories/reminder_service.dart';
import 'package:stashly/features/reminders/presentation/providers/item_reminder_provider.dart';

import '../../../helpers/failing_repositories.dart';
import '../../../helpers/fake_notifications.dart';
import '../../../helpers/test_database.dart';

import 'package:stashly/core/utils/load_status.dart';

void main() {
  late AppDatabase appDatabase;
  late FakeNotificationService notifications;
  late ReminderService service;
  late Item adapter;
  final tomorrow = DateTime.utc(2026, 1, 2, 18);

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    final locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
    );
    final items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase));
    notifications = FakeNotificationService();
    service = createReminderService(
      ReminderRepositoryImpl(ReminderLocalDataSource(appDatabase)),
      items,
      locations,
      notifications,
    );
    final office = await locations.createLocation(name: 'Office');
    adapter = await items.createItem(
      name: 'HDMI Adapter',
      locationId: office.id,
    );
  });

  tearDown(() => appDatabase.close());

  Future<ItemReminderProvider> loadedProvider() async {
    final provider = ItemReminderProvider(service, itemId: adapter.id);
    await provider.load();
    return provider;
  }

  test('starts loading and shows that there is no reminder', () async {
    final provider = ItemReminderProvider(service, itemId: adapter.id);
    expect(provider.status, LoadStatus.loading);

    await provider.load();

    expect(provider.status, LoadStatus.ready);
    expect(provider.reminder, isNull);
  });

  test('adds a reminder, then edits the same one', () async {
    final provider = await loadedProvider();

    expect(await provider.save(scheduledAt: tomorrow), isNull);
    final created = provider.reminder!;
    expect(created.scheduledAt, tomorrow);

    final later = tomorrow.add(const Duration(hours: 2));
    expect(await provider.save(scheduledAt: later, message: 'Pack it'), isNull);

    expect(provider.reminder!.id, created.id);
    expect(provider.reminder!.scheduledAt, later);
    expect(provider.reminder!.message, 'Pack it');
    expect(notifications.scheduled.keys, [created.id]);
    expect(provider.isBusy, isFalse);
  });

  test('removes the reminder', () async {
    final provider = await loadedProvider();
    await provider.save(scheduledAt: tomorrow);

    expect(await provider.remove(), isNull);

    expect(provider.reminder, isNull);
    expect(notifications.scheduled, isEmpty);
    await provider.load();
    expect(provider.reminder, isNull);
  });

  test('returns a friendly message and keeps the state on failure', () async {
    final provider = await loadedProvider();
    notifications.permissionGranted = false;

    final error = await provider.save(scheduledAt: tomorrow);

    expect(error, startsWith('Notifications are disabled.'));
    expect(provider.reminder, isNull);
    expect(provider.isBusy, isFalse);
  });

  test('rejects a past time', () async {
    final provider = await loadedProvider();

    final error = await provider.save(scheduledAt: DateTime.utc(2025, 1, 1));

    expect(error, 'Choose a time in the future.');
  });

  test('ignores a second change while one is in progress', () async {
    final provider = await loadedProvider();

    final first = provider.save(scheduledAt: tomorrow);
    expect(provider.isBusy, isTrue);
    expect(
      await provider.save(scheduledAt: tomorrow),
      'Please wait until the current change is saved.',
    );

    expect(await first, isNull);
    expect(notifications.scheduled, hasLength(1));
  });

  test('reports a reminder that could not be loaded', () async {
    final failing = ReminderService(
      FailingReminderRepository(),
      FailingItemRepository(),
      FailingLocationRepository(),
      notifications,
    );
    final provider = ItemReminderProvider(failing, itemId: adapter.id);

    await provider.load();

    expect(provider.status, LoadStatus.error);
    expect(provider.errorMessage, testFailure.message);
  });
}
