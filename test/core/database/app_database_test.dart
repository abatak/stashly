import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/database/database_migrations.dart';

import '../../helpers/test_database.dart';

Future<List<Map<String, Object?>>> _schemaOf(Database db) => db.rawQuery(
  "SELECT type, name, sql FROM sqlite_master "
  "WHERE name NOT LIKE 'sqlite_%' ORDER BY name",
);

void main() {
  late Directory tempDir;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('stashly_db_test_');
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  group('fresh install', () {
    late AppDatabase appDatabase;

    setUp(() => appDatabase = createInMemoryAppDatabase());
    tearDown(() => appDatabase.close());

    test('opens at the current schema version', () async {
      final db = await appDatabase.database;

      expect(await db.getVersion(), DatabaseMigrations.currentVersion);
      expect(AppDatabase.schemaVersion, 7);
    });

    test('creates the locations and items tables with their indexes', () async {
      final db = await appDatabase.database;
      final names = (await _schemaOf(db)).map((row) => row['name']).toSet();

      expect(
        names,
        containsAll(<String>[
          'locations',
          'items',
          'idx_locations_parent_name',
          'idx_locations_root_name',
          'idx_items_location_id',
          'reminders',
          'idx_reminders_item_id',
          'tags',
          'item_tags',
          'idx_tags_name',
          'idx_item_tags_tag_id',
          'trg_delete_unused_tags',
          'idx_items_deleted_at',
          'item_events',
          'idx_item_events_item',
          'item_photos',
          'idx_item_photos_item',
        ]),
      );
    });

    test('enables foreign key enforcement', () async {
      final db = await appDatabase.database;
      final result = await db.rawQuery('PRAGMA foreign_keys');

      expect(result.single.values.single, 1);
    });

    test('reuses a single connection', () async {
      final first = await appDatabase.database;
      final second = await appDatabase.database;

      expect(identical(first, second), isTrue);
    });
  });

  group('migrations', () {
    test(
      'upgrading the empty version 1 database matches a fresh install',
      () async {
        final path = p.join(tempDir.path, 'upgrade.db');
        final legacy = await databaseFactoryFfi.openDatabase(
          path,
          options: OpenDatabaseOptions(version: 1, onCreate: (_, _) async {}),
        );
        await legacy.close();

        final upgraded = AppDatabase(
          path: path,
          databaseFactory: databaseFactoryFfi,
        );
        final fresh = createInMemoryAppDatabase();
        addTearDown(upgraded.close);
        addTearDown(fresh.close);

        final upgradedDb = await upgraded.database;
        expect(
          await upgradedDb.getVersion(),
          DatabaseMigrations.currentVersion,
        );
        expect(
          await _schemaOf(upgradedDb),
          await _schemaOf(await fresh.database),
        );
      },
    );

    test('upgrading version 2 keeps items and gives them no photo', () async {
      final path = p.join(tempDir.path, 'v2.db');
      final v2 = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 2,
          onCreate: (db, _) => DatabaseMigrations.run(db, from: 1, to: 2),
        ),
      );
      await v2.insert('locations', {
        'id': 'home',
        'name': 'Home',
        'created_at': 0,
        'updated_at': 0,
      });
      await v2.insert('items', {
        'id': 'cable',
        'name': 'HDMI Cable',
        'notes': 'Blue one',
        'location_id': 'home',
        'created_at': 1,
        'updated_at': 2,
      });
      await v2.close();

      final upgraded = AppDatabase(
        path: path,
        databaseFactory: databaseFactoryFfi,
      );
      addTearDown(upgraded.close);
      final db = await upgraded.database;

      expect(await db.getVersion(), DatabaseMigrations.currentVersion);
      expect((await db.query('items')).single, {
        'id': 'cable',
        'name': 'HDMI Cable',
        'notes': 'Blue one',
        'location_id': 'home',
        'created_at': 1,
        'updated_at': 2,
        'photo_path': null,
        'deleted_at': null,
        'status': 'in_place',
        'lent_to': null,
        'lent_until': null,
      });
      expect(await db.query('item_photos'), isEmpty);
    });

    test('upgrading version 3 keeps items and adds no reminders', () async {
      final path = p.join(tempDir.path, 'v3.db');
      final v3 = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 3,
          onCreate: (db, _) => DatabaseMigrations.run(db, from: 1, to: 3),
        ),
      );
      await v3.insert('locations', {
        'id': 'home',
        'name': 'Home',
        'created_at': 0,
        'updated_at': 0,
      });
      await v3.insert('items', {
        'id': 'cable',
        'name': 'HDMI Cable',
        'location_id': 'home',
        'photo_path': 'items/cable/photo.jpg',
        'created_at': 1,
        'updated_at': 2,
      });
      await v3.close();

      final upgraded = AppDatabase(
        path: path,
        databaseFactory: databaseFactoryFfi,
      );
      addTearDown(upgraded.close);
      final db = await upgraded.database;

      expect(await db.getVersion(), DatabaseMigrations.currentVersion);
      final item = (await db.query('items')).single;
      expect(item['name'], 'HDMI Cable');
      expect(item['photo_path'], 'items/cable/photo.jpg');
      expect(await db.query('reminders'), isEmpty);
      expect(await db.query('tags'), isEmpty);
      expect(await db.query('item_tags'), isEmpty);
    });

    test('upgrading version 4 keeps reminders and adds no tags', () async {
      final path = p.join(tempDir.path, 'v4.db');
      final v4 = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 4,
          onCreate: (db, _) => DatabaseMigrations.run(db, from: 1, to: 4),
        ),
      );
      await v4.insert('locations', {
        'id': 'home',
        'name': 'Home',
        'created_at': 0,
        'updated_at': 0,
      });
      await v4.insert('items', {
        'id': 'cable',
        'name': 'HDMI Cable',
        'location_id': 'home',
        'photo_path': 'items/cable/photo.jpg',
        'created_at': 1,
        'updated_at': 2,
      });
      await v4.insert('reminders', {
        'item_id': 'cable',
        'scheduled_at': 9,
        'message': 'Pack it',
        'created_at': 8,
      });
      await v4.close();

      final upgraded = AppDatabase(
        path: path,
        databaseFactory: databaseFactoryFfi,
      );
      addTearDown(upgraded.close);
      final db = await upgraded.database;

      expect(await db.getVersion(), DatabaseMigrations.currentVersion);
      expect((await db.query('items')).single['name'], 'HDMI Cable');
      expect((await db.query('reminders')).single['message'], 'Pack it');
      expect(await db.query('tags'), isEmpty);
      expect(await db.query('item_tags'), isEmpty);
    });

    test(
      'upgrading version 5 keeps photos, tags and starts items in place',
      () async {
        final path = p.join(tempDir.path, 'v5.db');
        final v5 = await databaseFactoryFfi.openDatabase(
          path,
          options: OpenDatabaseOptions(
            version: 5,
            onCreate: (db, _) => DatabaseMigrations.run(db, from: 1, to: 5),
          ),
        );
        await v5.insert('locations', {
          'id': 'home',
          'name': 'Home',
          'created_at': 0,
          'updated_at': 0,
        });
        for (final (id, photo) in [
          ('cable', 'items/cable/photo.jpg'),
          ('keys', null),
        ]) {
          await v5.insert('items', {
            'id': id,
            'name': id,
            'location_id': 'home',
            'photo_path': photo,
            'created_at': 1,
            'updated_at': 2,
          });
        }
        await v5.insert('tags', {'id': 't', 'name': 'cables', 'created_at': 1});
        await v5.insert('item_tags', {'item_id': 'cable', 'tag_id': 't'});
        await v5.close();

        final upgraded = AppDatabase(
          path: path,
          databaseFactory: databaseFactoryFfi,
        );
        addTearDown(upgraded.close);
        final db = await upgraded.database;

        expect(await db.getVersion(), DatabaseMigrations.currentVersion);
        final items = await db.query('items', orderBy: 'id');
        expect(items.map((row) => row['status']), ['in_place', 'in_place']);
        expect(items.map((row) => row['deleted_at']), [null, null]);
        // The existing photo becomes the cover in the new photos table.
        final photos = await db.query('item_photos');
        expect(photos, hasLength(1));
        expect(photos.single['item_id'], 'cable');
        expect(photos.single['path'], 'items/cable/photo.jpg');
        expect(photos.single['position'], 0);
        expect((await db.query('item_tags')).single['tag_id'], 't');
        // Only the three allowed statuses can be stored.
        await expectLater(
          db.update('items', {'status': 'stolen'}, where: "id = 'keys'"),
          throwsA(isA<DatabaseException>()),
        );
      },
    );

    test('upgrading version 6 keeps places as ordinary places', () async {
      final path = p.join(tempDir.path, 'v6.db');
      final v6 = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 6,
          onCreate: (db, _) => DatabaseMigrations.run(db, from: 1, to: 6),
        ),
      );
      await v6.insert('locations', {
        'id': 'home',
        'name': 'Home',
        'created_at': 0,
        'updated_at': 0,
      });
      await v6.close();

      final upgraded = AppDatabase(
        path: path,
        databaseFactory: databaseFactoryFfi,
      );
      addTearDown(upgraded.close);
      final db = await upgraded.database;

      expect(await db.getVersion(), 7);
      final home = (await db.query('locations')).single;
      expect(home['name'], 'Home');
      expect(home['is_move'], 0);
      expect(home['box_number'], isNull);
      expect(home['unpacked_at'], isNull);
      // A place is either a move or not.
      await expectLater(
        db.update('locations', {'is_move': 2}),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('keeps existing data when reopening at the same version', () async {
      final path = p.join(tempDir.path, 'reopen.db');
      final first = AppDatabase(
        path: path,
        databaseFactory: databaseFactoryFfi,
      );
      final db = await first.database;
      await db.insert('locations', {
        'id': 'home',
        'name': 'Home',
        'created_at': 0,
        'updated_at': 0,
      });
      await first.close();

      final second = AppDatabase(
        path: path,
        databaseFactory: databaseFactoryFfi,
      );
      addTearDown(second.close);
      final rows = await (await second.database).query('locations');

      expect(rows.single['name'], 'Home');
    });

    test(
      'refuses to downgrade and leaves the newer database untouched',
      () async {
        final path = p.join(tempDir.path, 'newer.db');
        final newer = await databaseFactoryFfi.openDatabase(
          path,
          options: OpenDatabaseOptions(
            version: DatabaseMigrations.currentVersion + 1,
            onCreate: (db, _) async {
              await db.execute('CREATE TABLE future_data (value TEXT)');
              await db.insert('future_data', {'value': 'keep me'});
            },
          ),
        );
        await newer.close();

        final appDatabase = AppDatabase(
          path: path,
          databaseFactory: databaseFactoryFfi,
        );
        await expectLater(appDatabase.database, throwsA(isA<StateError>()));

        final reopened = await databaseFactoryFfi.openDatabase(path);
        addTearDown(reopened.close);
        expect(
          await reopened.getVersion(),
          DatabaseMigrations.currentVersion + 1,
        );
        expect(
          (await reopened.query('future_data')).single['value'],
          'keep me',
        );
      },
    );

    test('fails loudly when a migration step is missing', () async {
      final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      addTearDown(db.close);

      await expectLater(
        DatabaseMigrations.run(
          db,
          from: DatabaseMigrations.currentVersion,
          to: DatabaseMigrations.currentVersion + 1,
        ),
        throwsA(isA<StateError>()),
      );
    });
  });
}
