import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/errors/failures.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/locations/data/models/location_path_format.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late LocationRepositoryImpl repository;

  setUp(() {
    appDatabase = createInMemoryAppDatabase();
    repository = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
      clock: createTestClock(),
    );
  });

  tearDown(() => appDatabase.close());

  group('create and read', () {
    test('creates a root location and reads it back by id', () async {
      final home = await repository.createLocation(name: '  Home  ');

      expect(home.name, 'Home');
      expect(home.parentId, isNull);
      expect(home.createdAt, home.updatedAt);
      expect(await repository.getLocationById(home.id), home);
    });

    test('returns null for an unknown id', () async {
      expect(await repository.getLocationById('missing'), isNull);
    });

    test('rejects blank names', () async {
      await expectLater(
        repository.createLocation(name: '   '),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('rejects a parent that does not exist', () async {
      await expectLater(
        repository.createLocation(name: 'Shelf', parentId: 'missing'),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('stores names with numbers, symbols, accents and emoji', () async {
      final office = await repository.createLocation(name: 'Büro 📁 #1');

      expect(office.name, 'Büro 📁 #1');
      expect(await repository.getLocationById(office.id), office);
    });
  });

  group('hierarchy', () {
    test('returns direct children and root locations separately', () async {
      final home = await repository.createLocation(name: 'Home');
      final bedroom = await repository.createLocation(
        name: 'Bedroom',
        parentId: home.id,
      );
      final wardrobe = await repository.createLocation(
        name: 'Wardrobe',
        parentId: bedroom.id,
      );
      final office = await repository.createLocation(name: 'Office');

      expect(await repository.getChildLocations(null), [home, office]);
      expect(await repository.getChildLocations(home.id), [bedroom]);
      expect(await repository.getChildLocations(bedroom.id), [wardrobe]);
      expect(await repository.getChildLocations(wardrobe.id), isEmpty);
      expect(await repository.getAllLocations(), hasLength(4));
      expect(await repository.countLocations(), 4);
    });

    test('sorts siblings by name, ignoring case', () async {
      await repository.createLocation(name: 'garage');
      await repository.createLocation(name: 'Attic');
      await repository.createLocation(name: 'basement');

      final names = (await repository.getChildLocations(null))
          .map((location) => location.name);

      expect(names, ['Attic', 'basement', 'garage']);
    });
  });

  group('path and contents', () {
    test('returns the path from the root down to the location', () async {
      final home = await repository.createLocation(name: 'Home');
      final bedroom = await repository.createLocation(
        name: 'Bedroom',
        parentId: home.id,
      );
      final wardrobe = await repository.createLocation(
        name: 'Wardrobe',
        parentId: bedroom.id,
      );

      expect(await repository.getLocationPath(wardrobe.id), [
        home,
        bedroom,
        wardrobe,
      ]);
      expect(await repository.getLocationPath(home.id), [home]);
      expect(await repository.getLocationPath('missing'), isEmpty);
    });

    test('resolves several paths at once, sharing ancestors', () async {
      final home = await repository.createLocation(name: 'Home');
      final office = await repository.createLocation(
        name: 'Office',
        parentId: home.id,
      );
      final desk = await repository.createLocation(
        name: 'Desk',
        parentId: office.id,
      );
      final drawer = await repository.createLocation(
        name: 'Drawer 2',
        parentId: desk.id,
      );
      final bedroom = await repository.createLocation(
        name: 'Bedroom',
        parentId: home.id,
      );

      final paths = await repository.getLocationPaths({
        drawer.id,
        bedroom.id,
        home.id,
        'missing',
      });

      expect(paths[drawer.id], [home, office, desk, drawer]);
      expect(
        formatLocationPath(paths[drawer.id]!),
        'Home → Office → Desk → Drawer 2',
      );
      expect(paths[bedroom.id], [home, bedroom]);
      expect(paths[home.id], [home]);
      expect(paths.containsKey('missing'), isFalse);
      expect(await repository.getLocationPaths({}), isEmpty);
    });

    test('counts direct sub-locations and items', () async {
      final home = await repository.createLocation(name: 'Home');
      final bedroom = await repository.createLocation(
        name: 'Bedroom',
        parentId: home.id,
      );
      await repository.createLocation(name: 'Office', parentId: home.id);
      await repository.createLocation(name: 'Wardrobe', parentId: bedroom.id);
      await ItemRepositoryImpl(ItemLocalDataSource(appDatabase))
          .createItem(name: 'Keys', locationId: home.id);

      final homeContents = await repository.getLocationContents(home.id);
      final bedroomContents = await repository.getLocationContents(bedroom.id);
      final emptyContents = await repository.getLocationContents('missing');

      expect(homeContents.childLocationCount, 2);
      expect(homeContents.itemCount, 1);
      expect(bedroomContents.childLocationCount, 1);
      expect(bedroomContents.itemCount, 0);
      expect(emptyContents.isEmpty, isTrue);
    });
  });

  group('sibling name uniqueness', () {
    test('rejects duplicate root names, ignoring case', () async {
      await repository.createLocation(name: 'Home');

      await expectLater(
        repository.createLocation(name: 'home'),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('rejects duplicate names under the same parent', () async {
      final wardrobe = await repository.createLocation(name: 'Wardrobe');
      await repository.createLocation(name: 'Top Shelf', parentId: wardrobe.id);

      await expectLater(
        repository.createLocation(name: 'TOP SHELF', parentId: wardrobe.id),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('allows the same name under different parents', () async {
      final left = await repository.createLocation(name: 'Left Wardrobe');
      final right = await repository.createLocation(name: 'Right Wardrobe');

      await repository.createLocation(name: 'Top Shelf', parentId: left.id);
      await repository.createLocation(name: 'Top Shelf', parentId: right.id);

      expect(await repository.getAllLocations(), hasLength(4));
    });
  });

  group('update', () {
    test('renames and moves a location, keeping createdAt', () async {
      final home = await repository.createLocation(name: 'Home');
      final office = await repository.createLocation(name: 'Office');
      final desk = await repository.createLocation(
        name: 'Desk',
        parentId: home.id,
      );

      final updated = await repository.updateLocation(
        desk.id,
        name: 'Standing Desk',
        parentId: office.id,
      );

      expect(updated.name, 'Standing Desk');
      expect(updated.parentId, office.id);
      expect(updated.createdAt, desk.createdAt);
      expect(updated.updatedAt.isAfter(desk.updatedAt), isTrue);
      expect(await repository.getLocationById(desk.id), updated);
      expect(await repository.getChildLocations(home.id), isEmpty);
    });

    test('renaming a location keeps its items', () async {
      final home = await repository.createLocation(name: 'Home');
      final items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase));
      final keys = await items.createItem(name: 'Keys', locationId: home.id);

      await repository.updateLocation(home.id, name: 'House', parentId: null);

      expect((await items.getItemById(keys.id))!.locationId, home.id);
      expect(await items.getItemsByLocation(home.id), [keys]);
    });

    test('can turn a nested location into a root location', () async {
      final home = await repository.createLocation(name: 'Home');
      final garage = await repository.createLocation(
        name: 'Garage',
        parentId: home.id,
      );

      final updated = await repository.updateLocation(
        garage.id,
        name: garage.name,
        parentId: null,
      );

      expect(updated.parentId, isNull);
      expect(await repository.getChildLocations(null), hasLength(2));
    });

    test('prevents moving a location into itself or a descendant', () async {
      final home = await repository.createLocation(name: 'Home');
      final bedroom = await repository.createLocation(
        name: 'Bedroom',
        parentId: home.id,
      );

      await expectLater(
        repository.updateLocation(home.id, name: 'Home', parentId: home.id),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        repository.updateLocation(home.id, name: 'Home', parentId: bedroom.id),
        throwsA(isA<ValidationFailure>()),
      );
      expect((await repository.getLocationById(home.id))!.parentId, isNull);
    });

    test('rejects renaming to an existing sibling name', () async {
      await repository.createLocation(name: 'Home');
      final office = await repository.createLocation(name: 'Office');

      await expectLater(
        repository.updateLocation(office.id, name: 'HOME', parentId: null),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('reports a missing location', () async {
      await expectLater(
        repository.updateLocation('missing', name: 'Home', parentId: null),
        throwsA(isA<NotFoundFailure>()),
      );
    });
  });

  group('delete', () {
    test('deletes an empty location', () async {
      final home = await repository.createLocation(name: 'Home');

      await repository.deleteLocation(home.id);

      expect(await repository.getLocationById(home.id), isNull);
    });

    test('refuses to delete a location that has sub-locations', () async {
      final home = await repository.createLocation(name: 'Home');
      final bedroom = await repository.createLocation(
        name: 'Bedroom',
        parentId: home.id,
      );

      await expectLater(
        repository.deleteLocation(home.id),
        throwsA(isA<ValidationFailure>()),
      );
      expect(await repository.getLocationById(home.id), isNotNull);
      expect(await repository.getLocationById(bedroom.id), isNotNull);
    });

    test('refuses to delete a location that contains items', () async {
      final drawer = await repository.createLocation(name: 'Drawer');
      final items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase));
      final cable = await items.createItem(
        name: 'USB-C Cable',
        locationId: drawer.id,
      );

      await expectLater(
        repository.deleteLocation(drawer.id),
        throwsA(isA<ValidationFailure>()),
      );
      expect(await items.getItemById(cable.id), isNotNull);
    });

    test('reports a missing location', () async {
      await expectLater(
        repository.deleteLocation('missing'),
        throwsA(isA<NotFoundFailure>()),
      );
    });
  });
}
