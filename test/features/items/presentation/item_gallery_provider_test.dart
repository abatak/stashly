import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/errors/failures.dart';
import 'package:stashly/features/items/data/datasources/item_gallery_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_photo_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_photo_repository_impl.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/data/models/item.dart';
import 'package:stashly/features/items/data/datasources/photo_picker.dart';
import 'package:stashly/features/items/presentation/providers/item_gallery_provider.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';

import '../../../helpers/fake_photos.dart';
import '../../../helpers/test_database.dart';

import 'package:stashly/core/utils/load_status.dart';

class _SlowPicker implements PhotoPicker {
  final Completer<String?> result = Completer();

  @override
  Future<String?> pickPhoto(PhotoSource source) => result.future;
}

/// Uses real files in a temporary folder, so it runs outside testWidgets.
void main() {
  late AppDatabase appDatabase;
  late Directory documents;
  late Directory pickerCache;
  late ItemRepositoryImpl items;
  late ItemPhotoRepositoryImpl photos;
  late FakePhotoPicker picker;
  late Item adapter;
  late ItemGalleryProvider gallery;

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    documents = await Directory.systemTemp.createTemp('stashly_docs_');
    pickerCache = await Directory.systemTemp.createTemp('stashly_picked_');
    final files = ItemPhotoLocalDataSource(
      baseDirectory: () async => documents,
    );
    final galleryData = ItemGalleryLocalDataSource(appDatabase);
    final clock = createTestClock();
    items = ItemRepositoryImpl(
      ItemLocalDataSource(appDatabase),
      photoDataSource: files,
      galleryDataSource: galleryData,
      clock: clock,
    );
    photos = ItemPhotoRepositoryImpl(galleryData, files, clock: clock);
    final locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
    );
    final office = await locations.createLocation(name: 'Office');
    adapter = await items.createItem(name: 'Adapter', locationId: office.id);
    picker = FakePhotoPicker();
    gallery = ItemGalleryProvider(photos, picker, itemId: adapter.id);
    await gallery.load();
  });

  tearDown(() async {
    gallery.dispose();
    await appDatabase.close();
    await documents.delete(recursive: true);
    await pickerCache.delete(recursive: true);
  });

  Future<String> pickedFile(String name) async {
    final file = File(p.join(pickerCache.path, name));
    await file.writeAsBytes([1, 2, 3]);
    return file.path;
  }

  test('starts empty and adds photos from the chosen source', () async {
    expect(gallery.photos, isEmpty);
    picker.enqueue(await pickedFile('a.jpg'));
    picker.enqueue(await pickedFile('b.jpg'));

    expect(await gallery.add(PhotoSource.gallery), isNull);
    expect(await gallery.add(PhotoSource.camera), isNull);

    expect(picker.requests, [PhotoSource.gallery, PhotoSource.camera]);
    expect(gallery.photos, hasLength(2));
    expect(await File(gallery.photos.first.file!).exists(), isTrue);
    expect(
      (await items.getItemById(adapter.id))!.photoPath,
      gallery.photos.first.photo.path,
    );
  });

  test('a cancelled picker changes nothing', () async {
    picker.enqueue(null);

    expect(await gallery.add(PhotoSource.camera), isNull);

    expect(gallery.photos, isEmpty);
  });

  test('explains a denied permission or an unusable image', () async {
    const denied = PermissionFailure('Camera access is required.');
    picker.enqueue(denied);
    expect(await gallery.add(PhotoSource.camera), denied.message);

    picker.enqueue(await pickedFile('notes.txt'));
    expect(
      await gallery.add(PhotoSource.gallery),
      'This photo can’t be used. Choose a different one.',
    );
    expect(gallery.photos, isEmpty);
  });

  test('removes a photo and deletes its file', () async {
    picker.enqueue(await pickedFile('a.jpg'));
    await gallery.add(PhotoSource.gallery);
    final file = gallery.photos.single.file!;

    expect(await gallery.remove(gallery.photos.single.photo.id), isNull);

    expect(gallery.photos, isEmpty);
    expect(await File(file).exists(), isFalse);
  });

  test('makes another photo the cover', () async {
    picker.enqueue(await pickedFile('a.jpg'));
    picker.enqueue(await pickedFile('b.jpg'));
    await gallery.add(PhotoSource.gallery);
    await gallery.add(PhotoSource.gallery);
    final second = gallery.photos.last.photo.id;

    expect(await gallery.makeCover(second), isNull);

    expect(gallery.photos.first.photo.id, second);
  });

  test('shows a missing file as missing so it can be removed', () async {
    picker.enqueue(await pickedFile('a.jpg'));
    await gallery.add(PhotoSource.gallery);
    await File(gallery.photos.single.file!).delete();

    await gallery.load();

    expect(gallery.status, LoadStatus.ready);
    expect(gallery.photos.single.file, isNull);
    expect(await gallery.remove(gallery.photos.single.photo.id), isNull);
  });

  test('is busy while a photo is being picked', () async {
    final slow = _SlowPicker();
    final busy = ItemGalleryProvider(photos, slow, itemId: adapter.id);
    addTearDown(busy.dispose);

    final pending = busy.add(PhotoSource.gallery);
    expect(busy.isBusy, isTrue);
    expect(await busy.add(PhotoSource.gallery), isNull, reason: 'ignored');

    slow.result.complete(null);
    await pending;
    expect(busy.isBusy, isFalse);
  });
}
