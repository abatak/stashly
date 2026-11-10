import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/error/failures.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/locations/domain/entities/location.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late ItemRepositoryImpl repository;
  late Location drawer;
  late Location shelf;

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    final clock = createTestClock();
    repository = ItemRepositoryImpl(
      ItemLocalDataSource(appDatabase),
      clock: clock,
    );
    final locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
      clock: clock,
    );
    drawer = await locations.createLocation(name: 'Drawer');
    shelf = await locations.createLocation(name: 'Shelf');
  });

  tearDown(() => appDatabase.close());

  group('create and read', () {
    test('creates an item in a location and reads it back', () async {
      final adapter = await repository.createItem(
        name: ' HDMI Adapter ',
        locationId: drawer.id,
        notes: '  4K capable ',
      );

      expect(adapter.name, 'HDMI Adapter');
      expect(adapter.notes, '4K capable');
      expect(adapter.locationId, drawer.id);
      expect(await repository.getItemById(adapter.id), adapter);
    });

    test('stores blank notes as null', () async {
      final passport = await repository.createItem(
        name: 'Passport',
        locationId: drawer.id,
        notes: '   ',
      );

      expect((await repository.getItemById(passport.id))!.notes, isNull);
    });

    test('counts items and returns the newest first', () async {
      expect(await repository.countItems(), 0);
      expect(await repository.getRecentItems(), isEmpty);

      final older = await repository.createItem(
        name: 'USB-C Cable',
        locationId: drawer.id,
      );
      final newer = await repository.createItem(
        name: 'HDMI Adapter',
        locationId: shelf.id,
      );

      expect(await repository.countItems(), 2);
      expect(await repository.getRecentItems(limit: 1), [newer]);
      expect(await repository.getRecentItems(), [newer, older]);
    });

    test('returns null for an unknown id', () async {
      expect(await repository.getItemById('missing'), isNull);
    });

    test('rejects blank names', () async {
      await expectLater(
        repository.createItem(name: '', locationId: drawer.id),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('rejects a location that does not exist', () async {
      await expectLater(
        repository.createItem(name: 'Passport', locationId: 'missing'),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('stores names with numbers, symbols, accents and emoji', () async {
      final keys = await repository.createItem(
        name: '🔑 Café keys #2',
        locationId: drawer.id,
        notes: 'naïve\nsecond line',
      );

      expect(keys.name, '🔑 Café keys #2');
      expect(keys.notes, 'naïve\nsecond line');
      expect(await repository.getItemById(keys.id), keys);
    });

    test('allows items with the same name', () async {
      await repository.createItem(name: 'USB-C Cable', locationId: drawer.id);
      await repository.createItem(name: 'USB-C Cable', locationId: drawer.id);

      expect(await repository.getItemsByLocation(drawer.id), hasLength(2));
    });
  });

  group('location association', () {
    test('lists items per location and all items', () async {
      final cable = await repository.createItem(
        name: 'USB-C Cable',
        locationId: drawer.id,
      );
      final adapter = await repository.createItem(
        name: 'HDMI Adapter',
        locationId: drawer.id,
      );
      final jacket = await repository.createItem(
        name: 'Winter Jacket',
        locationId: shelf.id,
      );

      expect(await repository.getItemsByLocation(drawer.id), [adapter, cable]);
      expect(await repository.getItemsByLocation(shelf.id), [jacket]);
      expect(await repository.getAllItems(), [adapter, cable, jacket]);
    });
  });

  group('update', () {
    test('edits and moves an item, keeping createdAt', () async {
      final cable = await repository.createItem(
        name: 'USB-C Cable',
        locationId: drawer.id,
      );

      final updated = await repository.updateItem(
        cable.id,
        name: 'USB-C Cable (2m)',
        locationId: shelf.id,
        notes: 'Braided',
      );

      expect(updated.name, 'USB-C Cable (2m)');
      expect(updated.locationId, shelf.id);
      expect(updated.notes, 'Braided');
      expect(updated.createdAt, cable.createdAt);
      expect(updated.updatedAt.isAfter(cable.updatedAt), isTrue);
      expect(await repository.getItemById(cable.id), updated);
      expect(await repository.getItemsByLocation(drawer.id), isEmpty);
    });

    test('rejects moving to a location that does not exist', () async {
      final cable = await repository.createItem(
        name: 'USB-C Cable',
        locationId: drawer.id,
      );

      await expectLater(
        repository.updateItem(
          cable.id,
          name: cable.name,
          locationId: 'missing',
          notes: null,
        ),
        throwsA(isA<ValidationFailure>()),
      );
      expect((await repository.getItemById(cable.id))!.locationId, drawer.id);
    });

    test('reports a missing item', () async {
      await expectLater(
        repository.updateItem(
          'missing',
          name: 'Passport',
          locationId: drawer.id,
          notes: null,
        ),
        throwsA(isA<NotFoundFailure>()),
      );
    });
  });

  group('move', () {
    test('changes only the location and updatedAt', () async {
      final adapter = await repository.createItem(
        name: 'HDMI Adapter',
        locationId: drawer.id,
        notes: 'USB-C to HDMI',
      );

      final moved = await repository.moveItem(adapter.id, locationId: shelf.id);

      expect(moved.locationId, shelf.id);
      expect(moved.name, adapter.name);
      expect(moved.notes, adapter.notes);
      expect(moved.createdAt, adapter.createdAt);
      expect(moved.updatedAt.isAfter(adapter.updatedAt), isTrue);
      expect(await repository.getItemById(adapter.id), moved);
      expect(await repository.getItemsByLocation(drawer.id), isEmpty);
      expect(await repository.getItemsByLocation(shelf.id), [moved]);
    });

    test('rejects a location that does not exist', () async {
      final adapter = await repository.createItem(
        name: 'HDMI Adapter',
        locationId: drawer.id,
      );

      await expectLater(
        repository.moveItem(adapter.id, locationId: 'missing'),
        throwsA(isA<ValidationFailure>()),
      );
      expect((await repository.getItemById(adapter.id))!.locationId, drawer.id);
    });

    test('reports a missing item', () async {
      await expectLater(
        repository.moveItem('missing', locationId: shelf.id),
        throwsA(isA<NotFoundFailure>()),
      );
    });
  });

  group('delete', () {
    test('deletes only the requested item', () async {
      final cable = await repository.createItem(
        name: 'USB-C Cable',
        locationId: drawer.id,
      );
      final adapter = await repository.createItem(
        name: 'HDMI Adapter',
        locationId: drawer.id,
      );

      await repository.trashItem(cable.id);
      expect(await repository.getItemsByLocation(drawer.id), [adapter]);
      expect((await repository.getItemById(cable.id))!.isTrashed, isTrue);

      await repository.deleteItemPermanently(cable.id);
      expect(await repository.getItemById(cable.id), isNull);
    });

    test('reports a missing item', () async {
      await expectLater(
        repository.trashItem('missing'),
        throwsA(isA<NotFoundFailure>()),
      );
    });
  });
}
