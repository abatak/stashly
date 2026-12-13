import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/tags/data/datasources/tag_local_data_source.dart';
import 'package:stashly/features/tags/data/repositories/tag_repository_impl.dart';
import 'package:stashly/features/tags/presentation/providers/item_tags_provider.dart';

import '../../../helpers/failing_repositories.dart';
import '../../../helpers/test_database.dart';

import 'package:stashly/core/utils/load_status.dart';

void main() {
  late AppDatabase appDatabase;
  late TagRepositoryImpl tags;
  late String itemId;

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    tags = TagRepositoryImpl(TagLocalDataSource(appDatabase));
    final office = await LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
    ).createLocation(name: 'Office');
    itemId = (await ItemRepositoryImpl(
      ItemLocalDataSource(appDatabase),
    ).createItem(name: 'HDMI Adapter', locationId: office.id)).id;
  });

  tearDown(() => appDatabase.close());

  test('adds and removes tags for an item', () async {
    final provider = ItemTagsProvider(tags, itemId: itemId);
    await provider.load();

    expect(await provider.add('electronics'), isNull);
    expect(await provider.add('cables'), isNull);
    expect(provider.tags.map((tag) => tag.name), ['cables', 'electronics']);

    expect(await provider.remove(provider.tags.first), isNull);
    expect(provider.tags.map((tag) => tag.name), ['electronics']);
    provider.dispose();
  });

  test('reports storage errors', () async {
    final provider = ItemTagsProvider(FailingTagRepository(), itemId: itemId);

    await provider.load();

    expect(provider.status, LoadStatus.error);
    expect(provider.errorMessage, testFailure.message);
    provider.dispose();
  });
}
