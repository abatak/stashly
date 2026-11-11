import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/domain/entities/item.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/locations/domain/entities/location.dart';
import 'package:stashly/features/search/presentation/providers/search_provider.dart';
import 'package:stashly/features/tags/data/datasources/tag_local_data_source.dart';
import 'package:stashly/features/tags/data/repositories/tag_repository_impl.dart';

import '../../../helpers/failing_repositories.dart';
import '../../../helpers/test_database.dart';

class _CountingItemRepository extends ItemRepositoryImpl {
  _CountingItemRepository(super.dataSource, {super.clock});

  final List<String> queries = [];
  Completer<void>? gate;

  @override
  Future<List<Item>> searchItems(
    String query, {
    String? tagId,
    ItemStatus? status,
    bool hasPhoto = false,
  }) async {
    final gate = this.gate;
    queries.add(query);
    final results = await super.searchItems(
      query,
      tagId: tagId,
      status: status,
      hasPhoto: hasPhoto,
    );
    await gate?.future;
    return results;
  }
}

void main() {
  const debounce = Duration(milliseconds: 20);

  late AppDatabase appDatabase;
  late _CountingItemRepository items;
  late LocationRepositoryImpl locations;
  late TagRepositoryImpl tags;
  late Location home;
  late Location drawer;
  late SearchProvider provider;

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    final clock = createTestClock();
    items = _CountingItemRepository(
      ItemLocalDataSource(appDatabase),
      clock: clock,
    );
    locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
      clock: clock,
    );
    tags = TagRepositoryImpl(TagLocalDataSource(appDatabase), clock: clock);
    home = await locations.createLocation(name: 'Home');
    drawer = await locations.createLocation(name: 'Drawer', parentId: home.id);
    await items.createItem(name: 'HDMI Adapter', locationId: drawer.id);
    await items.createItem(name: 'HDMI Cable', locationId: home.id);
    provider = SearchProvider(items, locations, tags, debounce: debounce);
  });

  tearDown(() async {
    provider.dispose();
    await appDatabase.close();
  });

  Future<void> waitForDebounce() => Future<void>.delayed(debounce * 3);

  test('starts idle without querying', () {
    expect(provider.status, SearchStatus.idle);
    expect(provider.query, isEmpty);
    expect(provider.results, isEmpty);
    expect(items.queries, isEmpty);
  });

  test('debounces typing into a single search', () async {
    provider
      ..updateQuery('h')
      ..updateQuery('hd')
      ..updateQuery('hdm');
    expect(items.queries, isEmpty);

    await waitForDebounce();

    expect(items.queries, ['hdm']);
    expect(provider.status, SearchStatus.ready);
    expect(provider.query, 'hdm');
  });

  test('returns results with their location paths', () async {
    await provider.searchNow('  hdmi ');

    expect(provider.query, 'hdmi');
    expect(provider.results.map((r) => r.item.name), [
      'HDMI Adapter',
      'HDMI Cable',
    ]);
    expect(provider.results.first.locationPath, [home, drawer]);
    expect(provider.results.last.locationPath, [home]);
  });

  test('shows loading while a search is running', () async {
    items.gate = Completer<void>();
    final search = provider.searchNow('hdmi');

    expect(provider.status, SearchStatus.loading);

    items.gate!.complete();
    await search;
    expect(provider.status, SearchStatus.ready);
  });

  test('reports an empty result when nothing matches', () async {
    await provider.searchNow('passport');

    expect(provider.status, SearchStatus.ready);
    expect(provider.results, isEmpty);
  });

  test('blank input clears without querying the database', () async {
    await provider.searchNow('hdmi');
    items.queries.clear();

    provider.updateQuery('   ');
    await waitForDebounce();
    await provider.searchNow('');

    expect(items.queries, isEmpty);
    expect(provider.status, SearchStatus.idle);
    expect(provider.results, isEmpty);
  });

  test('clear cancels a pending search and resets state', () async {
    await provider.searchNow('hdmi');
    provider
      ..updateQuery('cable')
      ..clear();
    await waitForDebounce();

    expect(items.queries, ['hdmi']);
    expect(provider.status, SearchStatus.idle);
    expect(provider.query, isEmpty);
    expect(provider.results, isEmpty);
  });

  test('ignores results from an outdated search', () async {
    final gate = items.gate = Completer<void>();
    final slow = provider.searchNow('adapter');
    items.gate = null;
    await provider.searchNow('cable');

    gate.complete();
    await slow;

    expect(provider.status, SearchStatus.ready);
    expect(provider.query, 'cable');
    expect(provider.results.map((r) => r.item.name), ['HDMI Cable']);
  });

  test('refresh picks up changes made elsewhere', () async {
    await provider.searchNow('hdmi');
    final adapter = provider.results.first.item;
    await items.moveItem(adapter.id, locationId: home.id);

    await provider.refresh();

    expect(provider.results.first.locationPath, [home]);
  });

  test('falls back to an empty path when the location is missing', () async {
    final stub = SearchProvider(
      items,
      _NoPathsLocationRepository(),
      tags,
      debounce: debounce,
    );
    addTearDown(stub.dispose);

    await stub.searchNow('adapter');

    expect(stub.results.single.locationPath, isEmpty);
  });

  test('shows the failure message when searching fails', () async {
    final failing = SearchProvider(
      FailingItemRepository(),
      locations,
      tags,
      debounce: debounce,
    );
    addTearDown(failing.dispose);

    await failing.searchNow('hdmi');

    expect(failing.status, SearchStatus.error);
    expect(failing.errorMessage, testFailure.message);
    expect(failing.query, 'hdmi');
  });

  test('filters results to the selected tag', () async {
    final adapter = (await items.getAllItems()).firstWhere(
      (item) => item.name == 'HDMI Adapter',
    );
    await tags.setItemTags(adapter.id, ['electronics']);
    final electronics = (await tags.getAllTags()).single;

    await provider.loadTags();
    await provider.selectTag(electronics.id);

    expect(provider.selectedTagId, electronics.id);
    expect(provider.results.map((r) => r.item.name), ['HDMI Adapter']);
    expect(provider.results.single.tags.map((tag) => tag.name), [
      'electronics',
    ]);

    await provider.selectTag(null);

    expect(provider.selectedTagId, isNull);
    expect(provider.status, SearchStatus.idle);
    expect(provider.results, isEmpty);
  });

  test('searching by tag name includes tagged items', () async {
    final adapter = (await items.getAllItems()).firstWhere(
      (item) => item.name == 'HDMI Adapter',
    );
    await tags.setItemTags(adapter.id, ['cables']);

    await provider.searchNow('CABLES');

    expect(provider.results.map((r) => r.item.name), ['HDMI Adapter']);
  });

  test('does not notify or search after dispose', () async {
    final disposable = SearchProvider(
      items,
      locations,
      tags,
      debounce: debounce,
    );
    disposable
      ..updateQuery('hdmi')
      ..dispose();

    await waitForDebounce();

    expect(items.queries, isEmpty);
  });
}

class _NoPathsLocationRepository extends FailingLocationRepository {
  @override
  Future<Map<String, List<Location>>> getLocationPaths(Set<String> ids) async =>
      const {};
}
