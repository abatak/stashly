import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/error/failures.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/domain/entities/item.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/tags/data/datasources/tag_local_data_source.dart';
import 'package:stashly/features/tags/data/repositories/tag_repository_impl.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late ItemRepositoryImpl items;
  late TagRepositoryImpl tags;
  late Item adapter;
  late Item cable;

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    final clock = createTestClock();
    items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase), clock: clock);
    tags = TagRepositoryImpl(TagLocalDataSource(appDatabase), clock: clock);
    final office = await LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
      clock: clock,
    ).createLocation(name: 'Office');
    adapter = await items.createItem(
      name: 'HDMI Adapter',
      locationId: office.id,
    );
    cable = await items.createItem(name: 'USB-C Cable', locationId: office.id);
  });

  tearDown(() => appDatabase.close());

  test('creates a tag, stripping # and surrounding space', () async {
    final tag = await tags.getOrCreateTag('  #Electronics ');

    expect(tag.name, 'Electronics');
    expect(await tags.getOrCreateTag('electronics'), tag);
  });

  test('assigns several tags to an item and reads them back', () async {
    final assigned = await tags.setItemTags(adapter.id, [
      'Electronics',
      'cables',
      'Work',
    ]);

    expect(assigned.map((tag) => tag.name), ['cables', 'Electronics', 'Work']);
    expect((await tags.getTagsForItem(adapter.id)).map((tag) => tag.name), [
      'cables',
      'Electronics',
      'Work',
    ]);
  });

  test('treats duplicate names as the same tag', () async {
    await tags.setItemTags(adapter.id, ['Cables', 'cables', '#CABLES']);

    final assigned = await tags.getTagsForItem(adapter.id);
    expect(assigned, hasLength(1));
    expect(assigned.single.name, 'Cables');
    expect(await tags.getAllTags(), hasLength(1));
  });

  test('shares a tag across items and removes it from one of them', () async {
    await tags.addTagToItem(adapter.id, 'cables');
    await tags.addTagToItem(cable.id, 'Cables');
    final tag = (await tags.getAllTags()).single;

    await tags.removeTagFromItem(adapter.id, tag.id);

    expect(await tags.getTagsForItem(adapter.id), isEmpty);
    expect((await tags.getTagsForItem(cable.id)).single.id, tag.id);
    expect(await tags.getAllTags(), [tag]);
  });

  test('deletes a tag when nothing uses it anymore', () async {
    final tag = await tags.addTagToItem(adapter.id, 'electronics');

    await tags.removeTagFromItem(adapter.id, tag.id);

    expect(await tags.getAllTags(), isEmpty);
  });

  test('replacing tags keeps ones that stay assigned', () async {
    await tags.setItemTags(adapter.id, ['electronics', 'cables']);
    final kept = await tags.setItemTags(adapter.id, ['cables', 'work']);

    expect(kept.map((tag) => tag.name), ['cables', 'work']);
    expect(await tags.getAllTags().then((all) => all.map((tag) => tag.name)), [
      'cables',
      'work',
    ]);
  });

  test(
    'deleting an item drops its unused tags and keeps shared ones',
    () async {
      await tags.setItemTags(adapter.id, ['electronics', 'cables']);
      await tags.setItemTags(cable.id, ['cables']);

      await items.deleteItemPermanently(adapter.id);

      expect(await tags.getTagsForItem(adapter.id), isEmpty);
      expect((await tags.getTagsForItem(cable.id)).map((tag) => tag.name), [
        'cables',
      ]);
      expect((await tags.getAllTags()).map((tag) => tag.name), ['cables']);
    },
  );

  test('rejects blank and overly long names', () async {
    await expectLater(
      tags.getOrCreateTag('   '),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      tags.getOrCreateTag('#'),
      throwsA(isA<ValidationFailure>()),
    );
    await expectLater(
      tags.getOrCreateTag('a' * 33),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('rejects assigning a tag to a missing item', () async {
    await expectLater(
      tags.addTagToItem('missing', 'cables'),
      throwsA(isA<NotFoundFailure>()),
    );
  });
}
