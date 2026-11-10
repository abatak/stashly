import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/domain/entities/item.dart';
import 'package:stashly/features/items/domain/repositories/item_repository.dart';
import 'package:stashly/features/items/presentation/providers/item_details_provider.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/locations/domain/entities/location.dart';
import 'package:stashly/features/reminders/data/datasources/reminder_local_data_source.dart';
import 'package:stashly/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:stashly/features/reminders/domain/services/reminder_service.dart';

import '../../../helpers/failing_repositories.dart';
import '../../../helpers/fake_notifications.dart';
import '../../../helpers/fake_photos.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late ItemRepositoryImpl items;
  late LocationRepositoryImpl locations;
  late ReminderRepositoryImpl reminders;
  late FakeNotificationService notifications;
  late Location home;
  late Location office;
  late Location bedroom;
  late Item adapter;

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    final clock = createTestClock();
    items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase), clock: clock);
    locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
      clock: clock,
    );
    reminders = ReminderRepositoryImpl(ReminderLocalDataSource(appDatabase));
    notifications = FakeNotificationService();
    home = await locations.createLocation(name: 'Home');
    office = await locations.createLocation(name: 'Office', parentId: home.id);
    bedroom = await locations.createLocation(
      name: 'Bedroom',
      parentId: home.id,
    );
    adapter = await items.createItem(
      name: 'HDMI Adapter',
      locationId: office.id,
      notes: 'USB-C to HDMI',
    );
  });

  tearDown(() => appDatabase.close());

  ReminderService reminderService(ItemRepository itemRepository) =>
      createReminderService(
        reminders,
        itemRepository,
        locations,
        notifications,
      );

  ItemDetailsProvider createProvider([String? itemId]) => ItemDetailsProvider(
    items,
    locations,
    FakePhotoPicker(),
    reminderService(items),
    itemId: itemId ?? adapter.id,
  );

  ItemDetailsProvider createFailingProvider() => ItemDetailsProvider(
    FailingItemRepository(),
    locations,
    FakePhotoPicker(),
    reminderService(FailingItemRepository()),
    itemId: adapter.id,
  );

  test('loads the item and the full path of its location', () async {
    final provider = createProvider();
    expect(provider.status, ItemDetailsStatus.loading);

    await provider.load();

    expect(provider.status, ItemDetailsStatus.ready);
    expect(provider.item, adapter);
    expect(provider.locationPath, [home, office]);
  });

  test('reports an item that no longer exists', () async {
    final provider = createProvider('missing');

    await provider.load();

    expect(provider.status, ItemDetailsStatus.error);
    expect(provider.errorMessage, 'This item no longer exists.');
  });

  test('reports storage errors', () async {
    final provider = createFailingProvider();

    await provider.load();

    expect(provider.status, ItemDetailsStatus.error);
    expect(provider.errorMessage, testFailure.message);
  });

  test('moves the item and shows the new path immediately', () async {
    final provider = createProvider();
    await provider.load();

    expect(await provider.moveTo([home, bedroom]), isNull);

    expect(provider.item!.locationId, bedroom.id);
    expect(provider.locationPath, [home, bedroom]);
    expect(await items.getItemsByLocation(office.id), isEmpty);
    expect(await items.getItemsByLocation(bedroom.id), [provider.item]);
  });

  test('picks up edits made elsewhere when reloaded', () async {
    final provider = createProvider();
    await provider.load();
    await items.updateItem(
      adapter.id,
      name: 'USB-C HDMI Adapter',
      locationId: office.id,
      notes: null,
    );

    await provider.load();

    expect(provider.status, ItemDetailsStatus.ready);
    expect(provider.item!.name, 'USB-C HDMI Adapter');
    expect(provider.item!.notes, isNull);
  });

  test('deleting moves the item to the trash', () async {
    final provider = createProvider();
    await provider.load();

    expect(await provider.delete(), isNull);

    expect((await items.getItemById(adapter.id))!.isTrashed, isTrue);
    expect(await items.getItemsByLocation(adapter.locationId), isEmpty);
    expect(provider.isBusy, isFalse);
  });

  test('deleting silences reminders but keeps them for a restore', () async {
    final reminder = await reminderService(items).createReminder(
      itemId: adapter.id,
      scheduledAt: DateTime.utc(2026, 1, 2, 18),
    );
    expect(notifications.scheduled.keys, [reminder.id]);
    final provider = createProvider();
    await provider.load();

    expect(await provider.delete(), isNull);

    expect(await reminders.getReminderById(reminder.id), isNotNull);
    expect(notifications.scheduled, isEmpty);
    expect(notifications.cancelledItems, [adapter.id]);

    // Restoring brings the notification back.
    await items.restoreItem(adapter.id);
    await reminderService(items).rescheduleForItem(adapter.id);
    expect(notifications.scheduled.keys, [reminder.id]);
  });

  test(
    'still trashes the item when notifications cannot be cancelled',
    () async {
      await reminderService(items).createReminder(
        itemId: adapter.id,
        scheduledAt: DateTime.utc(2026, 1, 2, 18),
      );
      notifications.failNextCancel = true;
      final provider = createProvider();
      await provider.load();

      expect(await provider.delete(), isNull);

      expect((await items.getItemById(adapter.id))!.isTrashed, isTrue);
    },
  );

  test('keeps the reminder notifications when the item delete fails', () async {
    final provider = createFailingProvider();

    expect(await provider.delete(), testFailure.message);
    expect(notifications.cancelledItems, isEmpty);
  });

  test('returns a message when a change fails', () async {
    final provider = createFailingProvider();

    expect(await provider.delete(), testFailure.message);
    expect(await provider.moveTo([home, bedroom]), testFailure.message);
  });
}
