import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/error/failures.dart';
import 'package:stashly/features/items/data/datasources/item_event_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/data/repositories/item_status_repository_impl.dart';
import 'package:stashly/features/items/domain/entities/item.dart';
import 'package:stashly/features/items/domain/entities/item_event.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/locations/domain/entities/location.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late ItemRepositoryImpl items;
  late ItemStatusRepositoryImpl status;
  late Location garage;
  late Location shelf;
  late Location attic;
  late Item drill;

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    final clock = createTestClock();
    final dataSource = ItemLocalDataSource(appDatabase);
    items = ItemRepositoryImpl(dataSource, clock: clock);
    status = ItemStatusRepositoryImpl(
      dataSource,
      ItemEventLocalDataSource(appDatabase),
      clock: clock,
    );
    final locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
    );
    garage = await locations.createLocation(name: 'Garage');
    shelf = await locations.createLocation(name: 'Shelf', parentId: garage.id);
    attic = await locations.createLocation(name: 'Attic');
    drill = await items.createItem(name: 'Drill', locationId: shelf.id);
  });

  tearDown(() => appDatabase.close());

  test('a new item starts in place with a "created" event', () async {
    expect(drill.status, ItemStatus.inPlace);
    final history = await status.getHistory(drill.id);
    expect(history.single.kind, ItemEventKind.created);
    expect(history.single.toPath, 'Garage → Shelf');
  });

  test('lend and return record who had it and when it was due', () async {
    final due = DateTime.utc(2026, 5, 12);

    final lent = await status.lendItem(drill.id, to: '  Ana ', until: due);
    expect(lent.status, ItemStatus.lent);
    expect(lent.lentTo, 'Ana');
    expect(lent.lentUntil, due);
    expect(await status.countLentItems(), 1);

    final back = await status.markReturned(drill.id);
    expect(back.status, ItemStatus.inPlace);
    expect(back.lentTo, isNull);
    expect(await status.countLentItems(), 0);

    final history = await status.getHistory(drill.id);
    expect(history.map((e) => e.kind), [
      ItemEventKind.returned,
      ItemEventKind.lent,
      ItemEventKind.created,
    ]);
    expect(history[1].person, 'Ana');
    expect(history[1].until, due);
  });

  test('lending needs a name', () async {
    expect(
      () => status.lendItem(drill.id, to: '  '),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('moves record where the item came from and went', () async {
    await items.moveItem(drill.id, locationId: attic.id);
    await items.updateItem(
      drill.id,
      name: 'Drill',
      locationId: attic.id,
      notes: 'same place',
    );

    final history = await status.getHistory(drill.id);
    final moves = history.where((e) => e.kind == ItemEventKind.moved);
    expect(moves, hasLength(1), reason: 'saving without a move adds none');
    expect(moves.single.fromPath, 'Garage → Shelf');
    expect(moves.single.toPath, 'Attic');
  });

  test('missing, then found somewhere new, moves the item', () async {
    await status.markMissing(drill.id);
    expect((await items.getItemById(drill.id))!.status, ItemStatus.missing);

    final found = await status.markFound(drill.id, movedToLocationId: attic.id);

    expect(found.status, ItemStatus.inPlace);
    expect(found.locationId, attic.id);
    final kinds = (await status.getHistory(drill.id)).map((e) => e.kind);
    expect(kinds.take(3), [
      ItemEventKind.found,
      ItemEventKind.moved,
      ItemEventKind.missing,
    ]);
  });

  test('search filters by status, with or without text', () async {
    final saw = await items.createItem(name: 'Saw', locationId: shelf.id);
    await status.lendItem(saw.id, to: 'Ivo');

    expect(
      (await items.searchItems('', status: ItemStatus.lent)).map((i) => i.id),
      [saw.id],
    );
    expect(await items.searchItems('drill', status: ItemStatus.lent), isEmpty);
    expect(
      (await items.searchItems('s', status: ItemStatus.lent)).single.id,
      saw.id,
    );
  });

  test('history survives renaming the location', () async {
    final locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
    );
    await locations.updateLocation(
      shelf.id,
      name: 'Top shelf',
      parentId: garage.id,
    );

    final created = (await status.getHistory(drill.id)).single;
    expect(created.toPath, 'Garage → Shelf');
  });

  test('a trashed item cannot change status', () async {
    await items.trashItem(drill.id);

    expect(() => status.markMissing(drill.id), throwsA(isA<NotFoundFailure>()));
  });

  test('recent activity spans all items, newest first, with names', () async {
    final saw = await items.createItem(name: 'Saw', locationId: attic.id);
    await status.lendItem(drill.id, to: 'Ana');
    await status.markMissing(saw.id);
    await items.trashItem(saw.id);

    final activity = await status.getRecentActivity();
    expect(
      [for (final entry in activity) (entry.itemName, entry.event.kind)],
      [
        ('Saw', ItemEventKind.trashed),
        ('Saw', ItemEventKind.missing),
        ('Drill', ItemEventKind.lent),
        ('Saw', ItemEventKind.created),
        ('Drill', ItemEventKind.created),
      ],
    );
    expect(activity.first.isTrashed, isTrue);
    expect(activity[2].isTrashed, isFalse);
    expect(await status.getRecentActivity(limit: 2), hasLength(2));
  });

  test('counts missing items, ignoring the trash', () async {
    final saw = await items.createItem(name: 'Saw', locationId: attic.id);
    await status.markMissing(drill.id);
    await status.markMissing(saw.id);
    expect(await status.countMissingItems(), 2);

    await items.trashItem(saw.id);
    expect(await status.countMissingItems(), 1);
  });
}
