import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/error/failures.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/domain/entities/item.dart';
import 'package:stashly/features/items/domain/repositories/item_repository.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/locations/domain/entities/location.dart';
import 'package:stashly/features/reminders/data/datasources/reminder_local_data_source.dart';
import 'package:stashly/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:stashly/features/tags/data/datasources/tag_local_data_source.dart';
import 'package:stashly/features/tags/data/repositories/tag_repository_impl.dart';

import '../../helpers/fake_photos.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late DateTime now;
  late ItemRepositoryImpl items;
  late LocationRepositoryImpl locations;
  late InMemoryItemPhotoDataSource photos;
  late Location drawer;
  late Item adapter;
  late Item cable;

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    now = DateTime.utc(2026, 3, 1);
    photos = InMemoryItemPhotoDataSource();
    items = ItemRepositoryImpl(
      ItemLocalDataSource(appDatabase),
      photoDataSource: photos,
      clock: () => now,
    );
    locations = LocationRepositoryImpl(LocationLocalDataSource(appDatabase));
    drawer = await locations.createLocation(name: 'Drawer');
    adapter = await items.createItem(name: 'Adapter', locationId: drawer.id);
    cable = await items.createItem(name: 'Cable', locationId: drawer.id);
  });

  tearDown(() => appDatabase.close());

  test('trashed items leave lists, counts, recents and search', () async {
    await items.trashItem(adapter.id);

    expect(await items.getItemsByLocation(drawer.id), [cable]);
    expect(await items.getAllItems(), [cable]);
    expect(await items.countItems(), 1);
    expect(await items.getRecentItems(), [cable]);
    expect(await items.searchItems('adapter'), isEmpty);
    expect(
      (await locations.getLocationContents(drawer.id)).trashedItemCount,
      1,
    );
  });

  test('restore brings the item back unchanged', () async {
    await items.trashItem(adapter.id);

    final restored = await items.restoreItem(adapter.id);

    expect(restored.isTrashed, isFalse);
    expect(restored.name, 'Adapter');
    expect(await items.getItemsByLocation(drawer.id), hasLength(2));
    expect(await items.getTrashedItems(), isEmpty);
  });

  test('trashed items cannot be edited or trashed twice', () async {
    await items.trashItem(adapter.id);

    await expectLater(
      items.updateItem(
        adapter.id,
        name: 'X',
        locationId: drawer.id,
        notes: null,
      ),
      throwsA(isA<NotFoundFailure>()),
    );
    await expectLater(
      items.trashItem(adapter.id),
      throwsA(isA<NotFoundFailure>()),
    );
    await expectLater(
      items.restoreItem(cable.id),
      throwsA(isA<NotFoundFailure>()),
    );
  });

  test('items older than the retention period are purged', () async {
    await items.setItemPhoto(adapter.id, sourcePath: '/picked/a.jpg');
    await items.trashItem(adapter.id);
    now = now.add(const Duration(days: 10));
    await items.trashItem(cable.id);

    now = now.add(trashRetention - const Duration(days: 5));
    await items.purgeExpiredTrash();

    expect(await items.getItemById(adapter.id), isNull);
    expect(photos.files, isEmpty);
    expect((await items.getTrashedItems()).single.id, cable.id);
  });

  test('empty trash deletes every trashed item for good', () async {
    await items.trashItem(adapter.id);
    await items.trashItem(cable.id);

    expect(await items.emptyTrash(), 2);

    expect(await items.getItemById(adapter.id), isNull);
    expect(await items.getItemById(cable.id), isNull);
  });

  test('a location with only trashed items can be deleted with them', () async {
    await items.trashItem(adapter.id);
    await items.trashItem(cable.id);
    final contents = await locations.getLocationContents(drawer.id);
    expect(contents.isEmpty, isTrue);

    await locations.deleteLocation(drawer.id);

    expect(await locations.getLocationById(drawer.id), isNull);
    expect(await items.getTrashedItems(), isEmpty);
  });

  test('an active item still blocks deleting its location', () async {
    await items.trashItem(adapter.id);

    await expectLater(
      locations.deleteLocation(drawer.id),
      throwsA(isA<ValidationFailure>()),
    );
    expect((await items.getTrashedItems()).single.id, adapter.id);
  });

  test('tags and reminders of trashed items are hidden', () async {
    final tags = TagRepositoryImpl(TagLocalDataSource(appDatabase));
    final reminders = ReminderRepositoryImpl(
      ReminderLocalDataSource(appDatabase),
      clock: () => now,
    );
    await tags.setItemTags(adapter.id, ['tools']);
    await reminders.createReminder(
      itemId: adapter.id,
      scheduledAt: now.add(const Duration(days: 1)),
    );

    await items.trashItem(adapter.id);

    expect(await tags.getAllTags(), isEmpty);
    expect(await reminders.countUpcomingReminders(), 0);

    await items.restoreItem(adapter.id);
    expect((await tags.getAllTags()).single.name, 'tools');
    expect(await reminders.countUpcomingReminders(), 1);
  });
}
