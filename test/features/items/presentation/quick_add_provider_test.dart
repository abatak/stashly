import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/presentation/providers/quick_add_provider.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/locations/domain/entities/location.dart';
import 'package:stashly/features/reminders/data/datasources/reminder_local_data_source.dart';
import 'package:stashly/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:stashly/features/tags/data/datasources/tag_local_data_source.dart';
import 'package:stashly/features/tags/data/repositories/tag_repository_impl.dart';

import '../../../helpers/fake_notifications.dart';
import '../../../helpers/fake_photos.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late ItemRepositoryImpl items;
  late LocationRepositoryImpl locations;
  late TagRepositoryImpl tags;
  late ReminderRepositoryImpl reminders;
  late FakePhotoPicker picker;
  late Location home;
  late Location desk;

  QuickAddProvider provider({String? locationId}) => QuickAddProvider(
    items,
    locations,
    tags,
    picker,
    createReminderService(
      reminders,
      items,
      locations,
      FakeNotificationService(),
    ),
    initialLocationId: locationId,
  );

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    final clock = createTestClock();
    items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase), clock: clock);
    locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
      clock: clock,
    );
    tags = TagRepositoryImpl(TagLocalDataSource(appDatabase), clock: clock);
    reminders = ReminderRepositoryImpl(
      ReminderLocalDataSource(appDatabase),
      clock: clock,
    );
    picker = FakePhotoPicker();
    home = await locations.createLocation(name: 'Home');
    desk = await locations.createLocation(name: 'Desk', parentId: home.id);
  });

  tearDown(() => appDatabase.close());

  test('creates an item with a location, notes and tags', () async {
    final add = provider(locationId: desk.id);
    await add.load();
    add
      ..addTag('electronics')
      ..addTag('#cables')
      ..addTag('Electronics');

    final error = await add.save(
      name: '  HDMI Adapter ',
      notes: ' USB-C to HDMI ',
    );

    expect(error, isNull);
    final saved = (await items.getAllItems()).single;
    expect(saved.name, 'HDMI Adapter');
    expect(saved.notes, 'USB-C to HDMI');
    expect(saved.locationId, desk.id);
    expect((await tags.getTagsForItem(saved.id)).map((tag) => tag.name), [
      'cables',
      'electronics',
    ]);
    add.dispose();
  });

  test('requires a location and a name', () async {
    final add = provider();
    await add.load();

    expect(
      await add.save(name: 'Passport', notes: ''),
      'Choose where this item is stored.',
    );

    add.selectLocation([home, desk]);
    expect(
      await add.save(name: '   ', notes: ''),
      'Enter a name for the item.',
    );
    expect(await items.getAllItems(), isEmpty);
    add.dispose();
  });

  test('persists an optional reminder', () async {
    final add = provider(locationId: desk.id);
    await add.load();
    add.setReminder(scheduledAt: DateTime.utc(2026, 1, 2, 18));

    expect(await add.save(name: 'Passport', notes: ''), isNull);

    final saved = (await items.getAllItems()).single;
    expect(await reminders.getRemindersForItem(saved.id), hasLength(1));
    add.dispose();
  });
}
