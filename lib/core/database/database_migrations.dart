import 'package:sqflite/sqflite.dart';

typedef DatabaseMigration = Future<void> Function(DatabaseExecutor db);

/// Versioned schema history for the local SQLite database.
///
/// A fresh install and an upgraded install run the exact same steps, so both
/// always end up with an identical schema.
///
/// Rules for adding a schema change:
/// * Never edit a migration that has shipped; add a new version instead.
/// * Bump [currentVersion] and register the new step in [_steps].
/// * Migrations must preserve existing rows (ALTER/INSERT...SELECT), never
///   drop user data.
///
/// History:
/// * 1 - empty baseline created by the foundation phase.
/// * 2 - `locations` (hierarchical) and `items`.
/// * 3 - optional `items.photo_path`.
/// * 4 - `reminders` for items.
/// * 5 - `tags` and `item_tags`. Existing items simply have no tags.
/// * 6 - trash (`items.deleted_at`), item status and lending, the
///   `item_events` history and `item_photos` for several photos per item.
///   Existing photos become each item's first photo; every item starts
///   "in place".
/// * 7 - moving mode: `locations.is_move` marks a move, its boxes carry a
///   `box_number` and `unpacked_at`. Existing places are neither.
abstract final class DatabaseMigrations {
  static const int baselineVersion = 1;
  static const int currentVersion = 7;

  static final Map<int, DatabaseMigration> _steps = {
    2: _createLocationsAndItems,
    3: _addItemPhotoPath,
    4: _createReminders,
    5: _createTags,
    6: _addTrashStatusHistoryAndPhotos,
    7: _addMovingBoxes,
  };

  /// Applies every step after [from] up to and including [to], in order.
  static Future<void> run(
    DatabaseExecutor db, {
    required int from,
    required int to,
  }) async {
    for (var version = from + 1; version <= to; version++) {
      final step = _steps[version];
      if (step == null) {
        throw StateError('Missing database migration to version $version.');
      }
      await step(db);
    }
  }

  static Future<void> _createLocationsAndItems(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE locations (
        id TEXT PRIMARY KEY NOT NULL,
        name TEXT NOT NULL COLLATE NOCASE CHECK (length(trim(name)) > 0),
        parent_id TEXT REFERENCES locations (id) ON DELETE RESTRICT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        CHECK (parent_id IS NULL OR parent_id <> id)
      )
    ''');

    // Sibling names are unique per parent. Two partial indexes are needed
    // because NULL parent IDs never collide in a regular UNIQUE index; they
    // also serve the parent_id lookups and foreign key checks.
    await db.execute('''
      CREATE UNIQUE INDEX idx_locations_parent_name
      ON locations (parent_id, name) WHERE parent_id IS NOT NULL
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX idx_locations_root_name
      ON locations (name) WHERE parent_id IS NULL
    ''');

    await db.execute('''
      CREATE TABLE items (
        id TEXT PRIMARY KEY NOT NULL,
        name TEXT NOT NULL COLLATE NOCASE CHECK (length(trim(name)) > 0),
        notes TEXT,
        location_id TEXT NOT NULL REFERENCES locations (id) ON DELETE RESTRICT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_items_location_id ON items (location_id)',
    );
  }

  /// Existing items keep all their data and simply have no photo (NULL).
  /// The column holds a reference to a file in the app's photo storage,
  /// never the image itself.
  static Future<void> _addItemPhotoPath(DatabaseExecutor db) async {
    await db.execute('ALTER TABLE items ADD COLUMN photo_path TEXT');
  }

  /// The integer ID doubles as the OS notification ID, which must be an
  /// int; AUTOINCREMENT guarantees an ID is never reused, so a new reminder
  /// can never collide with a notification left from a deleted one.
  /// Reminders are deleted together with their item.
  static Future<void> _createReminders(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE reminders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_id TEXT NOT NULL REFERENCES items (id) ON DELETE CASCADE,
        scheduled_at INTEGER NOT NULL,
        message TEXT,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_reminders_item_id ON reminders (item_id)',
    );
  }

  /// Tags are a many-to-many relationship with items. Removing the last
  /// assignment deletes the tag so unused names do not accumulate.
  static Future<void> _createTags(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE tags (
        id TEXT PRIMARY KEY NOT NULL,
        name TEXT NOT NULL COLLATE NOCASE CHECK (length(trim(name)) > 0),
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('CREATE UNIQUE INDEX idx_tags_name ON tags (name)');
    await db.execute('''
      CREATE TABLE item_tags (
        item_id TEXT NOT NULL REFERENCES items (id) ON DELETE CASCADE,
        tag_id TEXT NOT NULL REFERENCES tags (id) ON DELETE CASCADE,
        PRIMARY KEY (item_id, tag_id)
      )
    ''');
    await db.execute('CREATE INDEX idx_item_tags_tag_id ON item_tags (tag_id)');
    await db.execute('''
      CREATE TRIGGER trg_delete_unused_tags
      AFTER DELETE ON item_tags
      BEGIN
        DELETE FROM tags
        WHERE id = OLD.tag_id
          AND NOT EXISTS (
            SELECT 1 FROM item_tags WHERE tag_id = OLD.tag_id
          );
      END
    ''');
  }

  static Future<void> _addTrashStatusHistoryAndPhotos(
    DatabaseExecutor db,
  ) async {
    // Trashed items keep their row (and so their location) until purged.
    await db.execute('ALTER TABLE items ADD COLUMN deleted_at INTEGER');
    await db.execute('''
      ALTER TABLE items ADD COLUMN status TEXT NOT NULL DEFAULT 'in_place'
        CHECK (status IN ('in_place', 'lent', 'missing'))
    ''');
    await db.execute('ALTER TABLE items ADD COLUMN lent_to TEXT');
    await db.execute('ALTER TABLE items ADD COLUMN lent_until INTEGER');
    await db.execute('CREATE INDEX idx_items_deleted_at ON items (deleted_at)');

    // History stores location paths as text, so it stays readable after a
    // location is renamed or deleted; hence no foreign key to locations.
    await db.execute('''
      CREATE TABLE item_events (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_id TEXT NOT NULL REFERENCES items (id) ON DELETE CASCADE,
        kind TEXT NOT NULL,
        detail TEXT,
        at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_item_events_item ON item_events (item_id, at)',
    );

    await db.execute('''
      CREATE TABLE item_photos (
        id TEXT PRIMARY KEY NOT NULL,
        item_id TEXT NOT NULL REFERENCES items (id) ON DELETE CASCADE,
        path TEXT NOT NULL,
        position INTEGER NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_item_photos_item ON item_photos (item_id, position)',
    );
    // Each existing photo becomes that item's first (cover) photo.
    await db.execute('''
      INSERT INTO item_photos (id, item_id, path, position, created_at)
      SELECT lower(hex(randomblob(16))), id, photo_path, 0, updated_at
      FROM items WHERE photo_path IS NOT NULL
    ''');
  }

  static Future<void> _addMovingBoxes(DatabaseExecutor db) async {
    await db.execute(
      'ALTER TABLE locations ADD COLUMN is_move INTEGER NOT NULL DEFAULT 0 '
      'CHECK (is_move IN (0, 1))',
    );
    await db.execute('ALTER TABLE locations ADD COLUMN box_number INTEGER');
    await db.execute('ALTER TABLE locations ADD COLUMN unpacked_at INTEGER');
  }
}
