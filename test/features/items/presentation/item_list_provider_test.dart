import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/presentation/providers/item_list_provider.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/locations/data/models/location.dart';
import 'package:stashly/features/tags/data/datasources/tag_local_data_source.dart';
import 'package:stashly/features/tags/data/repositories/tag_repository_impl.dart';

import '../../../helpers/failing_repositories.dart';
import '../../../helpers/test_database.dart';

import 'package:stashly/core/utils/load_status.dart';

void main() {
  late AppDatabase appDatabase;
  late ItemRepositoryImpl items;
  late TagRepositoryImpl tags;
  late Location desk;

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase));
    tags = TagRepositoryImpl(TagLocalDataSource(appDatabase));
    desk = await LocationRepositoryImpl(LocationLocalDataSource(appDatabase))
        .createLocation(name: 'Desk');
  });

  tearDown(() => appDatabase.close());

  test('starts loading, then shows the items in the location', () async {
    final mouse = await items.createItem(name: 'Mouse', locationId: desk.id);
    final provider = ItemListProvider(items, tags, locationId: desk.id);
    final statuses = <LoadStatus>[];
    provider.addListener(() => statuses.add(provider.status));

    expect(provider.status, LoadStatus.loading);
    await provider.load();

    expect(statuses, [LoadStatus.loading, LoadStatus.ready]);
    expect(provider.items, [mouse]);
    expect(provider.tagsFor(mouse.id), isEmpty);
  });

  test('loads tags for the items in the location', () async {
    final mouse = await items.createItem(name: 'Mouse', locationId: desk.id);
    await tags.setItemTags(mouse.id, ['electronics', 'work']);
    final provider = ItemListProvider(items, tags, locationId: desk.id);

    await provider.load();

    expect(provider.tagsFor(mouse.id).map((tag) => tag.name), [
      'electronics',
      'work',
    ]);
  });

  test('is ready with an empty list when nothing is stored', () async {
    final provider = ItemListProvider(items, tags, locationId: desk.id);

    await provider.load();

    expect(provider.status, LoadStatus.ready);
    expect(provider.items, isEmpty);
  });

  test('refreshes without going back to loading', () async {
    final provider = ItemListProvider(items, tags, locationId: desk.id);
    await provider.load();
    await items.createItem(name: 'Mouse', locationId: desk.id);
    final statuses = <LoadStatus>[];
    provider.addListener(() => statuses.add(provider.status));

    await provider.load();

    expect(statuses, [LoadStatus.ready]);
    expect(provider.items, hasLength(1));
  });

  test('reports storage errors', () async {
    final provider = ItemListProvider(
      FailingItemRepository(),
      tags,
      locationId: desk.id,
    );

    await provider.load();

    expect(provider.status, LoadStatus.error);
    expect(provider.errorMessage, testFailure.message);
  });
}
