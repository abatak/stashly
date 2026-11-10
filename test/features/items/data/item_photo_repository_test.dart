import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/error/failures.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_photo_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/domain/entities/item.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/locations/domain/entities/location.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late Directory documents;
  late Directory pickerCache;
  late ItemRepositoryImpl repository;
  late Location office;
  late Location bedroom;
  late Item adapter;

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    documents = await Directory.systemTemp.createTemp('stashly_docs_');
    pickerCache = await Directory.systemTemp.createTemp('stashly_picked_');
    final clock = createTestClock();
    repository = ItemRepositoryImpl(
      ItemLocalDataSource(appDatabase),
      photoDataSource: ItemPhotoLocalDataSource(
        baseDirectory: () async => documents,
      ),
      clock: clock,
    );
    final locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
      clock: clock,
    );
    office = await locations.createLocation(name: 'Office');
    bedroom = await locations.createLocation(name: 'Bedroom');
    adapter = await repository.createItem(
      name: 'HDMI Adapter',
      locationId: office.id,
    );
  });

  tearDown(() async {
    await appDatabase.close();
    await documents.delete(recursive: true);
    await pickerCache.delete(recursive: true);
  });

  Future<String> pickedFile([String name = 'picked.jpg']) async {
    final file = File(p.join(pickerCache.path, name));
    await file.writeAsBytes([1, 2, 3]);
    return file.path;
  }

  Future<String?> fileOf(Item item) =>
      repository.findPhotoFile(item.photoPath!);

  Future<List<FileSystemEntity>> storedFiles() async {
    final folder = Directory(p.join(documents.path, 'stashly'));
    if (!await folder.exists()) return [];
    return folder.list(recursive: true).where((e) => e is File).toList();
  }

  test('items start without a photo and still work normally', () async {
    expect(adapter.photoPath, isNull);
    expect((await repository.getItemById(adapter.id))!.photoPath, isNull);
    expect(await repository.searchItems('hdmi'), [adapter]);
  });

  test('saves a copy of the photo and stores its reference', () async {
    final updated = await repository.setItemPhoto(
      adapter.id,
      sourcePath: await pickedFile(),
    );

    expect(updated.photoPath, startsWith('items/${adapter.id}/'));
    expect(updated.updatedAt.isAfter(adapter.updatedAt), isTrue);
    expect(await repository.getItemById(adapter.id), updated);
    expect(await fileOf(updated), isNotNull);
  });

  test(
    'replacing a photo updates the reference and deletes the old file',
    () async {
      final first = await repository.setItemPhoto(
        adapter.id,
        sourcePath: await pickedFile('first.jpg'),
      );
      final oldFile = await fileOf(first);

      final second = await repository.setItemPhoto(
        adapter.id,
        sourcePath: await pickedFile('second.jpg'),
      );

      expect(second.photoPath, isNot(first.photoPath));
      expect(
        (await repository.getItemById(adapter.id))!.photoPath,
        second.photoPath,
      );
      expect(await File(oldFile!).exists(), isFalse);
      expect(await storedFiles(), hasLength(1));
    },
  );

  test('keeps the old photo when the new image is unusable', () async {
    final first = await repository.setItemPhoto(
      adapter.id,
      sourcePath: await pickedFile(),
    );

    await expectLater(
      repository.setItemPhoto(
        adapter.id,
        sourcePath: p.join(pickerCache.path, 'missing.jpg'),
      ),
      throwsA(isA<ValidationFailure>()),
    );

    expect(await repository.getItemById(adapter.id), first);
    expect(await fileOf(first), isNotNull);
  });

  test('keeps the old photo and removes the new file when saving the '
      'reference fails', () async {
    final first = await repository.setItemPhoto(
      adapter.id,
      sourcePath: await pickedFile(),
    );
    final db = await appDatabase.database;
    await db.execute('''
      CREATE TRIGGER fail_photo_update BEFORE UPDATE OF photo_path ON items
      BEGIN SELECT RAISE(ABORT, 'disk full'); END
    ''');

    await expectLater(
      repository.setItemPhoto(
        adapter.id,
        sourcePath: await pickedFile('new.jpg'),
      ),
      throwsA(isA<DatabaseFailure>()),
    );

    expect(await repository.getItemById(adapter.id), first);
    expect(await fileOf(first), isNotNull);
    expect(await storedFiles(), hasLength(1));
  });

  test('does not store a file for an item that no longer exists', () async {
    await expectLater(
      repository.setItemPhoto('missing', sourcePath: await pickedFile()),
      throwsA(isA<NotFoundFailure>()),
    );
    expect(await storedFiles(), isEmpty);
  });

  test('reports storage failures without changing the item', () async {
    final unavailable = ItemRepositoryImpl(
      ItemLocalDataSource(appDatabase),
      photoDataSource: ItemPhotoLocalDataSource(
        baseDirectory: () async => Directory(p.join(documents.path, 'file')),
      ),
    );
    await File(p.join(documents.path, 'file')).writeAsString('not a folder');

    await expectLater(
      unavailable.setItemPhoto(adapter.id, sourcePath: await pickedFile()),
      throwsA(
        isA<StorageFailure>().having(
          (f) => f.message,
          'message',
          'Stashly could not save the photo.',
        ),
      ),
    );
    expect(await repository.getItemById(adapter.id), adapter);
  });

  test('removes the reference and deletes the file', () async {
    final withPhoto = await repository.setItemPhoto(
      adapter.id,
      sourcePath: await pickedFile(),
    );

    final removed = await repository.removeItemPhoto(adapter.id);

    expect(removed.photoPath, isNull);
    expect((await repository.getItemById(adapter.id))!.photoPath, isNull);
    expect(await repository.findPhotoFile(withPhoto.photoPath!), isNull);
    expect(await storedFiles(), isEmpty);
  });

  test('handles a photo file that has gone missing', () async {
    final withPhoto = await repository.setItemPhoto(
      adapter.id,
      sourcePath: await pickedFile(),
    );
    await File((await fileOf(withPhoto))!).delete();

    expect(await fileOf(withPhoto), isNull);
    final removed = await repository.removeItemPhoto(adapter.id);
    expect(removed.photoPath, isNull);
  });

  test('removing when there is no photo changes nothing', () async {
    expect(await repository.removeItemPhoto(adapter.id), adapter);
  });

  test('editing and moving keep the photo', () async {
    final withPhoto = await repository.setItemPhoto(
      adapter.id,
      sourcePath: await pickedFile(),
    );

    final edited = await repository.updateItem(
      adapter.id,
      name: 'USB-C Adapter',
      locationId: office.id,
      notes: null,
    );
    final moved = await repository.moveItem(adapter.id, locationId: bedroom.id);

    expect(edited.photoPath, withPhoto.photoPath);
    expect(moved.photoPath, withPhoto.photoPath);
    expect(
      (await repository.getItemById(adapter.id))!.photoPath,
      withPhoto.photoPath,
    );
  });

  test('deleting an item for good deletes its photo files', () async {
    await repository.setItemPhoto(adapter.id, sourcePath: await pickedFile());

    await repository.trashItem(adapter.id);
    expect(await storedFiles(), isNotEmpty, reason: 'kept while in trash');
    await repository.deleteItemPermanently(adapter.id);

    expect(await storedFiles(), isEmpty);
  });
}
