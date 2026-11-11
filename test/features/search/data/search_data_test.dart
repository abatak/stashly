import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_gallery_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_photo_repository_impl.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/domain/entities/item.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/tags/data/datasources/tag_local_data_source.dart';
import 'package:stashly/features/tags/data/repositories/tag_repository_impl.dart';

import '../../../helpers/fake_photos.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late ItemRepositoryImpl items;
  late LocationRepositoryImpl locations;
  late TagRepositoryImpl tags;

  setUp(() {
    appDatabase = createInMemoryAppDatabase();
    items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase));
    locations = LocationRepositoryImpl(LocationLocalDataSource(appDatabase));
    tags = TagRepositoryImpl(TagLocalDataSource(appDatabase));
  });

  tearDown(() => appDatabase.close());

  test('the photo filter keeps only items with a photo', () async {
    final office = await locations.createLocation(name: 'Office');
    final camera = await items.createItem(
      name: 'Camera',
      locationId: office.id,
    );
    await items.createItem(name: 'Cable', locationId: office.id);
    await ItemPhotoRepositoryImpl(
      ItemGalleryLocalDataSource(appDatabase),
      InMemoryItemPhotoDataSource(),
    ).addItemPhoto(camera.id, sourcePath: '/picked/camera.jpg');

    List<String> names(List<Item> found) => [for (final i in found) i.name];
    expect(names(await items.searchItems('', hasPhoto: true)), ['Camera']);
    expect(names(await items.searchItems('ca', hasPhoto: true)), ['Camera']);
    expect(names(await items.searchItems('ca')), ['Cable', 'Camera']);
  });

  test('tag usage counts active items, most used first', () async {
    final office = await locations.createLocation(name: 'Office');
    final a = await items.createItem(name: 'A', locationId: office.id);
    final b = await items.createItem(name: 'B', locationId: office.id);
    final c = await items.createItem(name: 'C', locationId: office.id);
    await tags.setItemTags(a.id, ['cables', 'tools']);
    await tags.setItemTags(b.id, ['cables']);
    await tags.setItemTags(c.id, ['tools', 'old']);
    await items.trashItem(c.id);

    final usage = await tags.getTagUsage();
    expect(
      [for (final u in usage) (u.tag.name, u.itemCount)],
      [('cables', 2), ('tools', 1)],
    );
  });

  test('child summaries count items in the whole subtree', () async {
    final home = await locations.createLocation(name: 'Home');
    final bedroom = await locations.createLocation(
      name: 'Bedroom',
      parentId: home.id,
    );
    final wardrobe = await locations.createLocation(
      name: 'Wardrobe',
      parentId: bedroom.id,
    );
    await locations.createLocation(name: 'Desk', parentId: bedroom.id);
    await items.createItem(name: 'Jacket', locationId: wardrobe.id);
    await items.createItem(name: 'Lamp', locationId: bedroom.id);

    final top = await locations.getChildSummaries(null);
    expect(
      [for (final s in top) (s.location.name, s.itemCount, s.childCount)],
      [('Home', 2, 1)],
    );
    final inHome = await locations.getChildSummaries(home.id);
    expect(
      [for (final s in inHome) (s.location.name, s.itemCount, s.childCount)],
      [('Bedroom', 2, 2)],
    );
  });
}
