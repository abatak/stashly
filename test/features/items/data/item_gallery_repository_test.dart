import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/error/failures.dart';
import 'package:stashly/features/items/data/datasources/item_gallery_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_photo_repository_impl.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/domain/entities/item.dart';
import 'package:stashly/features/items/domain/repositories/item_photo_repository.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';

import '../../../helpers/fake_photos.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late InMemoryItemPhotoDataSource files;
  late ItemRepositoryImpl items;
  late ItemPhotoRepositoryImpl photos;
  late Item drill;

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    files = InMemoryItemPhotoDataSource();
    final clock = createTestClock();
    final gallery = ItemGalleryLocalDataSource(appDatabase);
    items = ItemRepositoryImpl(
      ItemLocalDataSource(appDatabase),
      photoDataSource: files,
      galleryDataSource: gallery,
      clock: clock,
    );
    photos = ItemPhotoRepositoryImpl(gallery, files, clock: clock);
    final locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
    );
    final garage = await locations.createLocation(name: 'Garage');
    drill = await items.createItem(name: 'Drill', locationId: garage.id);
  });

  tearDown(() => appDatabase.close());

  Future<String?> cover() async =>
      (await items.getItemById(drill.id))!.photoPath;

  test('photos are added in order and the first becomes the cover', () async {
    final first = await photos.addItemPhoto(drill.id, sourcePath: '/a.jpg');
    final second = await photos.addItemPhoto(drill.id, sourcePath: '/b.jpg');

    final stored = await photos.getItemPhotos(drill.id);
    expect(stored.map((p) => p.id), [first.id, second.id]);
    expect(stored.first.isCover, isTrue);
    expect(await cover(), first.path);
  });

  test('stops at the maximum number of photos', () async {
    for (var i = 0; i < maxPhotosPerItem; i++) {
      await photos.addItemPhoto(drill.id, sourcePath: '/$i.jpg');
    }

    await expectLater(
      photos.addItemPhoto(drill.id, sourcePath: '/extra.jpg'),
      throwsA(isA<ValidationFailure>()),
    );
    expect(files.files, hasLength(maxPhotosPerItem));
  });

  test('any photo can become the cover', () async {
    final first = await photos.addItemPhoto(drill.id, sourcePath: '/a.jpg');
    final second = await photos.addItemPhoto(drill.id, sourcePath: '/b.jpg');
    final third = await photos.addItemPhoto(drill.id, sourcePath: '/c.jpg');

    await photos.setCoverPhoto(drill.id, third.id);

    final order = (await photos.getItemPhotos(drill.id)).map((p) => p.id);
    expect(order, [third.id, first.id, second.id]);
    expect(await cover(), third.path);
  });

  test('removing the cover promotes the next photo', () async {
    final first = await photos.addItemPhoto(drill.id, sourcePath: '/a.jpg');
    final second = await photos.addItemPhoto(drill.id, sourcePath: '/b.jpg');

    await photos.removeItemPhoto(drill.id, first.id);

    final remaining = await photos.getItemPhotos(drill.id);
    expect(remaining.single.id, second.id);
    expect(remaining.single.position, 0);
    expect(await cover(), second.path);
    expect(files.files, {second.path});

    await photos.removeItemPhoto(drill.id, second.id);
    expect(await cover(), isNull);
  });

  test('replacing the cover keeps the other photos', () async {
    await photos.addItemPhoto(drill.id, sourcePath: '/a.jpg');
    final second = await photos.addItemPhoto(drill.id, sourcePath: '/b.jpg');

    final updated = await items.setItemPhoto(drill.id, sourcePath: '/new.jpg');

    final stored = await photos.getItemPhotos(drill.id);
    expect(stored, hasLength(2));
    expect(stored.first.path, updated.photoPath);
    expect(stored.last.id, second.id);
    expect(files.files, hasLength(2), reason: 'old cover file deleted');
  });

  test('a trashed item cannot get new photos', () async {
    await items.trashItem(drill.id);

    await expectLater(
      photos.addItemPhoto(drill.id, sourcePath: '/a.jpg'),
      throwsA(isA<NotFoundFailure>()),
    );
    expect(files.files, isEmpty, reason: 'copied file cleaned up');
  });

  test('finds files for several references at once', () async {
    final a = await photos.addItemPhoto(drill.id, sourcePath: '/a.jpg');

    final found = await photos.findPhotoFiles({a.path, 'items/x/gone.jpg'});

    expect(found.keys, [a.path]);
  });
}
