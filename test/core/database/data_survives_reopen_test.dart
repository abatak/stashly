import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_photo_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/reminders/data/datasources/reminder_local_data_source.dart';
import 'package:stashly/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:stashly/features/tags/data/datasources/tag_local_data_source.dart';
import 'package:stashly/features/tags/data/repositories/tag_repository_impl.dart';

void main() {
  late Directory tempDir;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('stashly_reopen_');
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  test(
    'nested locations, items, notes, photos and reminders survive reopen',
    () async {
      final dbPath = p.join(tempDir.path, AppDatabase.defaultFileName);
      final documents = Directory(p.join(tempDir.path, 'documents'));
      await documents.create();

      final first = AppDatabase(
        path: dbPath,
        databaseFactory: databaseFactoryFfi,
      );
      final locations = LocationRepositoryImpl(LocationLocalDataSource(first));
      final items = ItemRepositoryImpl(
        ItemLocalDataSource(first),
        photoDataSource: ItemPhotoLocalDataSource(
          baseDirectory: () async => documents,
        ),
      );
      final reminders = ReminderRepositoryImpl(ReminderLocalDataSource(first));

      final home = await locations.createLocation(name: 'Home');
      final office = await locations.createLocation(
        name: 'Office',
        parentId: home.id,
      );
      final desk = await locations.createLocation(
        name: 'Desk',
        parentId: office.id,
      );
      final drawer = await locations.createLocation(
        name: 'Drawer 2',
        parentId: desk.id,
      );
      final item = await items.createItem(
        name: 'HDMI Adapter',
        locationId: drawer.id,
        notes: 'Blue one\nUSB-C',
      );

      final picked = File(p.join(tempDir.path, 'picked.jpg'));
      await picked.writeAsBytes([1, 2, 3]);
      final withPhoto = await items.setItemPhoto(
        item.id,
        sourcePath: picked.path,
      );
      final reminder = await reminders.createReminder(
        itemId: item.id,
        scheduledAt: DateTime.utc(2026, 6, 1, 18),
        message: 'Take it to work',
      );
      final tags = TagRepositoryImpl(TagLocalDataSource(first));
      await tags.setItemTags(item.id, ['electronics', 'cables']);
      await first.close();

      final second = AppDatabase(
        path: dbPath,
        databaseFactory: databaseFactoryFfi,
      );
      addTearDown(second.close);
      final locations2 = LocationRepositoryImpl(
        LocationLocalDataSource(second),
      );
      final items2 = ItemRepositoryImpl(
        ItemLocalDataSource(second),
        photoDataSource: ItemPhotoLocalDataSource(
          baseDirectory: () async => documents,
        ),
      );
      final reminders2 = ReminderRepositoryImpl(
        ReminderLocalDataSource(second),
      );

      expect((await locations2.getLocationPath(drawer.id)).map((l) => l.name), [
        'Home',
        'Office',
        'Desk',
        'Drawer 2',
      ]);

      final loaded = await items2.getItemById(item.id);
      expect(loaded!.name, 'HDMI Adapter');
      expect(loaded.notes, 'Blue one\nUSB-C');
      expect(loaded.locationId, drawer.id);
      expect(loaded.photoPath, withPhoto.photoPath);
      expect(await items2.findPhotoFile(loaded.photoPath!), isNotNull);

      final storedReminder = await reminders2.getReminderById(reminder.id);
      expect(storedReminder, reminder);

      final storedTags = await TagRepositoryImpl(TagLocalDataSource(second))
          .getTagsForItem(item.id);
      expect(storedTags.map((tag) => tag.name), ['cables', 'electronics']);
    },
  );

  test('uses write-ahead logging and folds it back in on close', () async {
    final dbPath = p.join(tempDir.path, AppDatabase.defaultFileName);
    final database = AppDatabase(
      path: dbPath,
      databaseFactory: databaseFactoryFfi,
    );
    final locations = LocationRepositoryImpl(LocationLocalDataSource(database));
    await locations.createLocation(name: 'Garage');

    final db = await database.database;
    final mode = await db.rawQuery('PRAGMA journal_mode');
    expect(mode.single.values.single, 'wal');

    // A backup copies the main file after closing, so nothing may be left
    // only in the log.
    await database.close();
    expect(File('$dbPath-wal').existsSync(), isFalse);
    final copy = p.join(tempDir.path, 'copy.db');
    await File(dbPath).copy(copy);
    final reopened = AppDatabase(
      path: copy,
      databaseFactory: databaseFactoryFfi,
    );
    final names = await LocationRepositoryImpl(
      LocationLocalDataSource(reopened),
    ).getAllLocations();
    expect(names.map((l) => l.name), ['Garage']);
    await reopened.close();
  });
}
