import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/locations/domain/entities/location.dart';
import 'package:stashly/features/tags/data/datasources/tag_local_data_source.dart';
import 'package:stashly/features/tags/data/repositories/tag_repository_impl.dart';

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

  Future<void> addItems(List<String> names) async {
    for (final name in names) {
      await repository.createItem(name: name, locationId: drawer.id);
    }
  }

  Future<List<String>> searchNames(String query) async =>
      (await repository.searchItems(query)).map((item) => item.name).toList();

  group('matching', () {
    setUp(
      () => addItems([
        'HDMI Adapter',
        'USB-C Adapter',
        'HDMI Cable',
        'Wireless Mouse',
        'Laptop Charger',
      ]),
    );

    test('returns nothing for empty or blank queries', () async {
      expect(await searchNames(''), isEmpty);
      expect(await searchNames('   '), isEmpty);
    });

    test('finds an exact name', () async {
      expect(await searchNames('Wireless Mouse'), ['Wireless Mouse']);
    });

    test('finds partial matches anywhere in the name', () async {
      expect(await searchNames('adapter'), ['HDMI Adapter', 'USB-C Adapter']);
      expect(await searchNames('charg'), ['Laptop Charger']);
    });

    test('ignores case and surrounding whitespace', () async {
      expect(await searchNames('  hdmi '), ['HDMI Adapter', 'HDMI Cable']);
      expect(await searchNames('HDMI'), ['HDMI Adapter', 'HDMI Cable']);
      expect(await searchNames('HdMi'), ['HDMI Adapter', 'HDMI Cable']);
    });

    test('returns an empty list when nothing matches', () async {
      expect(await searchNames('passport'), isEmpty);
    });
  });

  group('tags', () {
    test(
      'finds items by tag name, ignoring case and matching partially',
      () async {
        final adapter = await repository.createItem(
          name: 'HDMI Adapter',
          locationId: drawer.id,
        );
        final cable = await repository.createItem(
          name: 'USB-C Cable',
          locationId: drawer.id,
        );
        await repository.createItem(name: 'Passport', locationId: drawer.id);
        final tags = TagRepositoryImpl(TagLocalDataSource(appDatabase));
        await tags.setItemTags(adapter.id, ['Electronics', 'cables']);
        await tags.setItemTags(cable.id, ['Cables']);
        final cablesId = (await tags.getAllTags())
            .firstWhere((tag) => tag.name.toLowerCase() == 'cables')
            .id;

        expect(await searchNames('electronics'), ['HDMI Adapter']);
        expect(await searchNames('CABLES'), ['HDMI Adapter', 'USB-C Cable']);
        expect(await searchNames('elec'), ['HDMI Adapter']);
        expect(
          (await repository.searchItems(
            '',
            tagId: cablesId,
          )).map((item) => item.name),
          ['HDMI Adapter', 'USB-C Cable'],
        );
        expect(
          (await repository.searchItems(
            'passport',
            tagId: cablesId,
          )).map((item) => item.name),
          isEmpty,
        );
      },
    );
  });

  group('ordering', () {
    test('puts exact, then prefix, then other matches first', () async {
      await addItems([
        'USB-C Adapter',
        'Adapter Kit',
        'Adapter',
        'Old adapter',
      ]);

      expect(await searchNames('adapter'), [
        'Adapter',
        'Adapter Kit',
        'Old adapter',
        'USB-C Adapter',
      ]);
    });

    test('caps the number of results', () async {
      await addItems([
        for (var i = 0; i < ItemRepositoryImpl.searchResultLimit + 5; i++)
          'Cable ${i.toString().padLeft(3, '0')}',
      ]);

      expect(
        await repository.searchItems('cable'),
        hasLength(ItemRepositoryImpl.searchResultLimit),
      );
    });
  });

  group('special characters', () {
    setUp(
      () => addItems([
        '100% Cotton Shirt',
        'my_file backup',
        "Kid's Toy",
        'The "Good" Scissors',
        'Plan; Box',
        r'C:\ Drive',
        'Plain Shirt',
      ]),
    );

    test('treats LIKE wildcards literally', () async {
      expect(await searchNames('%'), ['100% Cotton Shirt']);
      expect(await searchNames('_'), ['my_file backup']);
      expect(await searchNames('0% c'), ['100% Cotton Shirt']);
    });

    test('finds accents and emoji in names', () async {
      await addItems(['Café keys 🔑', 'naïve adapter']);

      expect(await searchNames('Café'), ['Café keys 🔑']);
      expect(await searchNames('🔑'), ['Café keys 🔑']);
      expect(await searchNames('naïve'), ['naïve adapter']);
    });

    test('handles quotes, semicolons and backslashes safely', () async {
      expect(await searchNames("'"), ["Kid's Toy"]);
      expect(await searchNames('"good"'), ['The "Good" Scissors']);
      expect(await searchNames(';'), ['Plan; Box']);
      expect(await searchNames(r'\'), [r'C:\ Drive']);
      expect(await searchNames("'; DROP TABLE items; --"), isEmpty);
      expect(await repository.getAllItems(), hasLength(7));
    });
  });

  group('reflects changes', () {
    test('finds a newly created item', () async {
      expect(await searchNames('passport'), isEmpty);
      await addItems(['Passport']);

      expect(await searchNames('passport'), ['Passport']);
    });

    test('finds a renamed item by its new name only', () async {
      final item = await repository.createItem(
        name: 'HDMI Adapter',
        locationId: drawer.id,
      );
      await repository.updateItem(
        item.id,
        name: 'Video Dongle',
        locationId: drawer.id,
        notes: null,
      );

      expect(await searchNames('hdmi'), isEmpty);
      expect(await searchNames('dongle'), ['Video Dongle']);
    });

    test('no longer finds an item in the trash', () async {
      final item = await repository.createItem(
        name: 'HDMI Adapter',
        locationId: drawer.id,
      );
      await repository.trashItem(item.id);

      expect(await searchNames('hdmi'), isEmpty);
    });

    test('returns the new location of a moved item', () async {
      final item = await repository.createItem(
        name: 'HDMI Adapter',
        locationId: drawer.id,
      );
      await repository.moveItem(item.id, locationId: shelf.id);

      expect(
        (await repository.searchItems('hdmi')).single.locationId,
        shelf.id,
      );
    });
  });
}
