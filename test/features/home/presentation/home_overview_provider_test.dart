import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/home/presentation/providers/home_overview_provider.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/tags/data/datasources/tag_local_data_source.dart';
import 'package:stashly/features/tags/data/repositories/tag_repository_impl.dart';

import '../../../helpers/failing_repositories.dart';
import '../../../helpers/test_database.dart';

import 'package:stashly/core/utils/load_status.dart';

void main() {
  late AppDatabase appDatabase;
  late ItemRepositoryImpl items;
  late LocationRepositoryImpl locations;
  late TagRepositoryImpl tags;

  HomeOverviewProvider provider() =>
      HomeOverviewProvider(items, locations, tags);

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    final clock = createTestClock();
    items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase), clock: clock);
    locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
      clock: clock,
    );
    tags = TagRepositoryImpl(TagLocalDataSource(appDatabase), clock: clock);
  });

  tearDown(() => appDatabase.close());

  test('counts zero on an empty database', () async {
    final overview = provider();

    await overview.load();

    expect(overview.status, LoadStatus.ready);
    expect(overview.itemCount, 0);
    expect(overview.locationCount, 0);
    expect(overview.spaces, isEmpty);
    expect(overview.recentItems, isEmpty);
    overview.dispose();
  });

  test(
    'counts items and locations, sums each place and lists recent items',
    () async {
      final office = await locations.createLocation(name: 'Office');
      final desk = await locations.createLocation(
        name: 'Desk',
        parentId: office.id,
      );
      final older = await items.createItem(
        name: 'USB-C Cable',
        locationId: office.id,
      );
      final newer = await items.createItem(
        name: 'HDMI Adapter',
        locationId: desk.id,
      );
      await tags.setItemTags(newer.id, ['cables']);
      final garage = await locations.createLocation(name: 'Garage');
      final trashed = await items.createItem(
        name: 'Broken lamp',
        locationId: garage.id,
      );
      await items.trashItem(trashed.id);

      final overview = provider();
      await overview.load();

      expect(overview.itemCount, 2);
      expect(overview.locationCount, 3);
      // Office holds its own item and the one in Desk; trashed items and
      // other places do not count.
      expect(
        overview.spaces.map(
          (space) => (space.location.name, space.itemCount, space.childCount),
        ),
        [('Garage', 0, 0), ('Office', 2, 1)],
      );
      expect(older.locationId, office.id);
      expect(overview.recentItems.map((entry) => entry.item.name), [
        'HDMI Adapter',
        'USB-C Cable',
      ]);
      expect(
        overview.recentItems.first.locationPath.map(
          (location) => location.name,
        ),
        ['Office', 'Desk'],
      );
      expect(overview.recentItems.first.tags.map((tag) => tag.name), [
        'cables',
      ]);
      overview.dispose();
    },
  );

  test('reports storage errors', () async {
    final overview = HomeOverviewProvider(
      FailingItemRepository(),
      locations,
      tags,
    );

    await overview.load();

    expect(overview.status, LoadStatus.error);
    expect(overview.errorMessage, testFailure.message);
    overview.dispose();
  });
}
