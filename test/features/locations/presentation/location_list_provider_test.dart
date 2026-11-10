import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/locations/domain/entities/location.dart';
import 'package:stashly/features/locations/presentation/providers/location_list_provider.dart';

import '../../../helpers/failing_repositories.dart';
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

  group('loading', () {
    test('goes from loading to ready with root locations', () async {
      final home = await repository.createLocation(name: 'Home');
      final provider = LocationListProvider(repository);
      final statuses = <LocationListStatus>[];
      provider.addListener(() => statuses.add(provider.status));

      expect(provider.status, LocationListStatus.loading);
      await provider.load();

      expect(statuses, [LocationListStatus.loading, LocationListStatus.ready]);
      expect(provider.currentLocation, isNull);
      expect(provider.path, isEmpty);
      expect(provider.children, [home]);
    });

    test('loads the current location, its path and its children', () async {
      final home = await repository.createLocation(name: 'Home');
      final bedroom = await repository.createLocation(
        name: 'Bedroom',
        parentId: home.id,
      );
      final wardrobe = await repository.createLocation(
        name: 'Wardrobe',
        parentId: bedroom.id,
      );
      final provider = LocationListProvider(repository, locationId: bedroom.id);

      await provider.load();

      expect(provider.currentLocation, bedroom);
      expect(provider.path, [home, bedroom]);
      expect(provider.children, [wardrobe]);
    });

    test('shows an empty list for a location without children', () async {
      final home = await repository.createLocation(name: 'Home');
      final provider = LocationListProvider(repository, locationId: home.id);

      await provider.load();

      expect(provider.status, LocationListStatus.ready);
      expect(provider.children, isEmpty);
    });

    test('reports a location that no longer exists', () async {
      final provider = LocationListProvider(repository, locationId: 'missing');

      await provider.load();

      expect(provider.status, LocationListStatus.error);
      expect(provider.errorMessage, 'This location no longer exists.');
    });

    test('reports storage errors', () async {
      final provider = LocationListProvider(FailingLocationRepository());

      await provider.load();

      expect(provider.status, LocationListStatus.error);
      expect(provider.errorMessage, 'Boom.');
    });
  });

  group('changes', () {
    test('creates a root location and refreshes the list', () async {
      final provider = LocationListProvider(repository);
      await provider.load();

      expect(await provider.createLocation('Home'), isNull);

      expect(provider.children.map((l) => l.name), ['Home']);
      expect(provider.children.single.parentId, isNull);
    });

    test('creates a child under the current location', () async {
      final home = await repository.createLocation(name: 'Home');
      final provider = LocationListProvider(repository, locationId: home.id);
      await provider.load();

      expect(await provider.createLocation('Bedroom'), isNull);

      expect(provider.children.single.name, 'Bedroom');
      expect(provider.children.single.parentId, home.id);
    });

    test('returns validation messages for invalid names', () async {
      await repository.createLocation(name: 'Home');
      final provider = LocationListProvider(repository);
      await provider.load();

      expect(
        await provider.createLocation(''),
        'Enter a name for the location.',
      );
      expect(
        await provider.createLocation('   '),
        'Enter a name for the location.',
      );
      expect(
        await provider.createLocation('home'),
        'A location with this name already exists here.',
      );
      expect(provider.children, hasLength(1));
    });

    test('ignores a second save while one is in progress', () async {
      final provider = LocationListProvider(repository);
      await provider.load();

      final results = await Future.wait([
        provider.createLocation('Home'),
        provider.createLocation('Office'),
      ]);

      expect(results.first, isNull);
      expect(results.last, isNotNull);
      expect(provider.children.map((l) => l.name), ['Home']);
    });

    test('renames a location', () async {
      final wardrobe = await repository.createLocation(name: 'Wardrobe');
      final provider = LocationListProvider(repository);
      await provider.load();

      expect(await provider.renameLocation(wardrobe, 'Closet'), isNull);

      expect(provider.children.single.name, 'Closet');
      expect(provider.children.single.id, wardrobe.id);
    });

    test('returns a message instead of throwing on storage errors', () async {
      final provider = LocationListProvider(FailingLocationRepository());

      expect(await provider.createLocation('Home'), 'Boom.');
    });
  });

  group('deletion', () {
    test('allows and deletes an empty location', () async {
      final home = await repository.createLocation(name: 'Home');
      final provider = LocationListProvider(repository);
      await provider.load();

      expect(await provider.checkDeletion(home), isA<DeletionAllowed>());
      expect(await provider.deleteLocation(home), isNull);
      expect(provider.children, isEmpty);
    });

    test('blocks deleting a location with sub-locations', () async {
      final home = await repository.createLocation(name: 'Home');
      await repository.createLocation(name: 'Bedroom', parentId: home.id);
      final provider = LocationListProvider(repository);
      await provider.load();

      final check = await provider.checkDeletion(home);

      expect(check, isA<DeletionBlocked>());
      expect((check as DeletionBlocked).contents.childLocationCount, 1);
      expect(await provider.deleteLocation(home), isNotNull);
      expect(provider.children, [home]);
    });

    test('blocks deleting a location that contains items', () async {
      final drawer = await repository.createLocation(name: 'Drawer');
      await ItemRepositoryImpl(ItemLocalDataSource(appDatabase))
          .createItem(name: 'Passport', locationId: drawer.id);
      final provider = LocationListProvider(repository);
      await provider.load();

      final check = await provider.checkDeletion(drawer);

      expect(check, isA<DeletionBlocked>());
      expect((check as DeletionBlocked).contents.itemCount, 1);
    });

    test('reports when the check itself fails', () async {
      final provider = LocationListProvider(FailingLocationRepository());
      final location = Location(
        id: 'home',
        name: 'Home',
        parentId: null,
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      );

      expect(
        await provider.checkDeletion(location),
        isA<DeletionCheckFailed>(),
      );
    });
  });
}
