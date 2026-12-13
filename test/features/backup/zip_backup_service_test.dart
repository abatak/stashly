import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/errors/failures.dart';
import 'package:stashly/features/backup/data/datasources/zip_backup_service.dart';
import 'package:stashly/features/items/data/datasources/item_gallery_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_photo_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_photo_repository_impl.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/reminders/data/datasources/reminder_local_data_source.dart';
import 'package:stashly/features/reminders/data/repositories/reminder_repository_impl.dart';

import '../../helpers/fake_notifications.dart';

/// Runs on real files in temporary folders: the database, the photos and
/// the backup ZIP all go through the same code as on a device.
void main() {
  late Directory root;
  late Directory documents;
  late AppDatabase database;
  late ItemRepositoryImpl items;
  late ItemPhotoRepositoryImpl photos;
  late LocationRepositoryImpl locations;
  late FakeNotificationService notifications;
  late ZipBackupService backups;
  late String savedBackup;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    root = await Directory.systemTemp.createTemp('stashly_backup_');
    documents = await Directory(p.join(root.path, 'documents')).create();
    final temporary = await Directory(p.join(root.path, 'tmp')).create();
    savedBackup = p.join(root.path, 'saved.zip');
    database = AppDatabase(
      path: p.join(root.path, 'db', 'stashly.db'),
      databaseFactory: databaseFactoryFfi,
    );
    await Directory(p.join(root.path, 'db')).create();
    final files = ItemPhotoLocalDataSource(
      baseDirectory: () async => documents,
    );
    final gallery = ItemGalleryLocalDataSource(database);
    items = ItemRepositoryImpl(
      ItemLocalDataSource(database),
      photoDataSource: files,
      galleryDataSource: gallery,
    );
    photos = ItemPhotoRepositoryImpl(gallery, files);
    locations = LocationRepositoryImpl(LocationLocalDataSource(database));
    notifications = FakeNotificationService();
    backups = ZipBackupService(
      database: database,
      reminders: createReminderService(
        ReminderRepositoryImpl(ReminderLocalDataSource(database)),
        items,
        locations,
        notifications,
      ),
      documentsDirectory: () async => documents,
      temporaryDirectory: () async => temporary,
      // The share sheet would let the user save it; the test keeps a copy.
      share: (path) => File(path).copy(savedBackup),
      pick: () async => savedBackup,
    );
  });

  tearDown(() async {
    await database.close();
    await root.delete(recursive: true);
  });

  Future<String> pickedPhoto() async {
    final file = File(p.join(root.path, 'picked.jpg'));
    await file.writeAsBytes([0xFF, 0xD8, 1, 2, 3]);
    return file.path;
  }

  Future<String> writeZip(Map<String, List<int>> entries) async {
    final path = p.join(root.path, 'crafted.zip');
    final archive = Archive();
    for (final MapEntry(:key, :value) in entries.entries) {
      archive.add(ArchiveFile.bytes(key, value));
    }
    await File(path).writeAsBytes(ZipEncoder().encode(archive));
    return path;
  }

  List<int> manifest({int schema = AppDatabase.schemaVersion}) => utf8.encode(
    jsonEncode({
      'app': 'stashly',
      'format': 1,
      'schemaVersion': schema,
      'createdAt': '2026-11-10T10:00:00Z',
      'items': 1,
      'photos': 0,
    }),
  );

  test('a backup restores items, locations and photos', () async {
    final garage = await locations.createLocation(name: 'Garage');
    final drill = await items.createItem(name: 'Drill', locationId: garage.id);
    await photos.addItemPhoto(drill.id, sourcePath: await pickedPhoto());

    final made = await backups.createAndShareBackup();
    expect(made.itemCount, 1);
    expect(made.photoCount, 1);
    expect(await backups.lastBackupAt(), isNotNull);

    // Things change after the backup.
    await items.trashItem(drill.id);
    await items.emptyTrash();
    await locations.createLocation(name: 'Attic');
    expect(await items.countItems(), 0);

    final prepared = await backups.prepareRestore(
      (await backups.pickBackupFile())!,
    );
    expect(prepared.manifest.itemCount, 1);
    await backups.restore(prepared);

    final restored = (await items.getAllItems()).single;
    expect(restored.name, 'Drill');
    expect((await locations.getChildLocations(null)).map((l) => l.name), [
      'Garage',
    ]);
    final photo = (await photos.getItemPhotos(drill.id)).single;
    final file = (await photos.findPhotoFiles({photo.path}))[photo.path];
    expect(await File(file!).readAsBytes(), [0xFF, 0xD8, 1, 2, 3]);
    expect(Directory(prepared.stagingPath).existsSync(), isFalse);
  });

  group('rejects', () {
    Future<void> expectRejected(String path, String message) async {
      await expectLater(
        backups.prepareRestore(path),
        throwsA(
          isA<ValidationFailure>().having((f) => f.message, 'message', message),
        ),
      );
    }

    const notABackup = 'This file isn’t a Stashly backup.';

    test('a file that is not a zip', () async {
      final path = p.join(root.path, 'notes.zip');
      await File(path).writeAsString('hello');
      await expectRejected(path, notABackup);
    });

    test('a zip without a manifest', () async {
      await expectRejected(
        await writeZip({
          'stashly.db': [1, 2, 3],
        }),
        notABackup,
      );
    });

    test('an entry that escapes the backup folder', () async {
      await expectRejected(
        await writeZip({
          'manifest.json': manifest(),
          'stashly.db': [1],
          '../outside.jpg': [1],
        }),
        notABackup,
      );
      expect(File(p.join(root.path, 'outside.jpg')).existsSync(), isFalse);
    });

    test('files that are not photos', () async {
      await expectRejected(
        await writeZip({
          'manifest.json': manifest(),
          'stashly.db': [1],
          'photos/items/abc/script.sh': [1],
        }),
        notABackup,
      );
    });

    test('a damaged database', () async {
      await expectRejected(
        await writeZip({
          'manifest.json': manifest(),
          'stashly.db': utf8.encode('definitely not sqlite'),
        }),
        notABackup,
      );
    });

    test('a backup from a newer version', () async {
      await expectRejected(
        await writeZip({
          'manifest.json': manifest(schema: AppDatabase.schemaVersion + 1),
          'stashly.db': [1],
        }),
        'This backup is from a newer version of Stashly. Update the app first.',
      );
    });
  });

  test('a restore that fails leaves the current data untouched', () async {
    final garage = await locations.createLocation(name: 'Garage');
    await items.createItem(name: 'Drill', locationId: garage.id);
    await backups.createAndShareBackup();
    await items.createItem(name: 'Saw', locationId: garage.id);

    final prepared = await backups.prepareRestore(savedBackup);
    // Something goes wrong after checking, e.g. storage corrupts the file.
    await File(p.join(prepared.stagingPath, 'stashly.db'))
        .writeAsString('broken');

    await expectLater(
      backups.restore(prepared),
      throwsA(isA<StorageFailure>()),
    );
    expect((await items.getAllItems()).map((i) => i.name), ['Drill', 'Saw']);
  });

  test('reminders of the restored data are scheduled again', () async {
    final garage = await locations.createLocation(name: 'Garage');
    final drill = await items.createItem(name: 'Drill', locationId: garage.id);
    final reminders = ReminderRepositoryImpl(ReminderLocalDataSource(database));
    await reminders.createReminder(
      itemId: drill.id,
      scheduledAt: DateTime.now().toUtc().add(const Duration(days: 30)),
    );
    await backups.createAndShareBackup();

    await backups.restore(await backups.prepareRestore(savedBackup));

    expect(notifications.cancelledAll, 1);
    expect(notifications.scheduled, hasLength(1));
  });
}
