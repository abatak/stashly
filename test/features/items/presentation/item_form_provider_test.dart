import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/presentation/providers/item_form_provider.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/locations/data/models/location.dart';

import '../../../helpers/failing_repositories.dart';
import '../../../helpers/test_database.dart';

import 'package:stashly/core/utils/load_status.dart';

void main() {
  late AppDatabase appDatabase;
  late ItemRepositoryImpl items;
  late LocationRepositoryImpl locations;
  late Location home;
  late Location desk;

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    final clock = createTestClock();
    items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase), clock: clock);
    locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
      clock: clock,
    );
    home = await locations.createLocation(name: 'Home');
    desk = await locations.createLocation(name: 'Desk', parentId: home.id);
  });

  tearDown(() => appDatabase.close());

  group('adding', () {
    test('preselects the location it was opened from', () async {
      final provider = ItemFormProvider(
        items,
        locations,
        initialLocationId: desk.id,
      );

      await provider.load();

      expect(provider.status, LoadStatus.ready);
      expect(provider.isEditing, isFalse);
      expect(provider.locationPath, [home, desk]);
    });

    test('saves a valid item with trimmed values', () async {
      final provider = ItemFormProvider(
        items,
        locations,
        initialLocationId: desk.id,
      );
      await provider.load();

      final error = await provider.save(
        name: '  HDMI Adapter ',
        notes: ' USB-C to HDMI ',
      );

      expect(error, isNull);
      final saved = (await items.getItemsByLocation(desk.id)).single;
      expect(saved.name, 'HDMI Adapter');
      expect(saved.notes, 'USB-C to HDMI');
      expect(provider.isSaving, isFalse);
    });

    test('rejects empty and whitespace-only names', () async {
      final provider = ItemFormProvider(
        items,
        locations,
        initialLocationId: desk.id,
      );
      await provider.load();

      expect(
        await provider.save(name: '', notes: ''),
        'Enter a name for the item.',
      );
      expect(
        await provider.save(name: '   ', notes: ''),
        'Enter a name for the item.',
      );
      expect(await items.getAllItems(), isEmpty);
    });

    test('requires a location', () async {
      final provider = ItemFormProvider(items, locations);
      await provider.load();

      expect(
        await provider.save(name: 'Passport', notes: ''),
        'Choose where this item is stored.',
      );
    });

    test('uses the location chosen in the picker', () async {
      final provider = ItemFormProvider(items, locations);
      await provider.load();

      provider.selectLocation([home, desk]);
      await provider.save(name: 'Passport', notes: '');

      expect((await items.getAllItems()).single.locationId, desk.id);
    });

    test('ignores a second save while one is in progress', () async {
      final provider = ItemFormProvider(
        items,
        locations,
        initialLocationId: desk.id,
      );
      await provider.load();

      final results = await Future.wait([
        provider.save(name: 'Mouse', notes: ''),
        provider.save(name: 'Mouse', notes: ''),
      ]);

      expect(results.first, isNull);
      expect(results.last, isNotNull);
      expect(await items.getAllItems(), hasLength(1));
    });
  });

  group('editing', () {
    test('loads the item and its location path', () async {
      final adapter = await items.createItem(
        name: 'HDMI Adapter',
        locationId: desk.id,
      );
      final provider = ItemFormProvider(items, locations, itemId: adapter.id);

      await provider.load();

      expect(provider.isEditing, isTrue);
      expect(provider.existingItem, adapter);
      expect(provider.locationPath, [home, desk]);
    });

    test('updates name, notes and location', () async {
      final adapter = await items.createItem(
        name: 'HDMI Adapter',
        locationId: desk.id,
      );
      final provider = ItemFormProvider(items, locations, itemId: adapter.id);
      await provider.load();

      provider.selectLocation([home]);
      final error = await provider.save(
        name: 'USB-C HDMI Adapter',
        notes: '4K',
      );

      expect(error, isNull);
      final updated = (await items.getItemById(adapter.id))!;
      expect(updated.name, 'USB-C HDMI Adapter');
      expect(updated.notes, '4K');
      expect(updated.locationId, home.id);
      expect(updated.updatedAt.isAfter(adapter.updatedAt), isTrue);
    });

    test('applies the same name validation as adding', () async {
      final adapter = await items.createItem(
        name: 'HDMI Adapter',
        locationId: desk.id,
      );
      final provider = ItemFormProvider(items, locations, itemId: adapter.id);
      await provider.load();

      expect(
        await provider.save(name: '  ', notes: ''),
        'Enter a name for the item.',
      );
      expect((await items.getItemById(adapter.id))!.name, 'HDMI Adapter');
    });

    test('reports an item that no longer exists', () async {
      final provider = ItemFormProvider(items, locations, itemId: 'missing');

      await provider.load();

      expect(provider.status, LoadStatus.error);
      expect(provider.errorMessage, 'This item no longer exists.');
    });
  });

  test('reports storage errors while loading', () async {
    final provider = ItemFormProvider(
      FailingItemRepository(),
      locations,
      itemId: 'any',
    );

    await provider.load();

    expect(provider.status, LoadStatus.error);
    expect(provider.errorMessage, testFailure.message);
  });
}
