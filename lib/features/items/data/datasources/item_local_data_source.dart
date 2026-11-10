import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/item.dart';
import '../../domain/entities/item_event.dart';
import 'item_event_local_data_source.dart';

/// SQLite access for the `items` table. Throws sqflite exceptions;
/// the repository translates them into failures.
///
/// Lists, counts and search only see active items; trashed items are read
/// through [findById] and [findTrashed]. Changes that belong in the item
/// history write their event in the same transaction.
class ItemLocalDataSource {
  ItemLocalDataSource(this._appDatabase);

  final AppDatabase _appDatabase;

  static const String _table = 'items';
  static const String _orderBy = 'name, created_at';
  static const String _active = 'deleted_at IS NULL';

  /// The database these items live in, for related data sources.
  AppDatabase get appDatabase => _appDatabase;

  Future<void> insert(Item item) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.insert(_table, _toRow(item));
      await ItemEventLocalDataSource.insert(
        txn,
        itemId: item.id,
        kind: ItemEventKind.created,
        at: item.createdAt,
        toPath: await ItemEventLocalDataSource.locationPathText(
          txn,
          item.locationId,
        ),
      );
    });
  }

  Future<Item?> findById(String id) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      _table,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  Future<List<Item>> findByLocation(String locationId) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      _table,
      where: 'location_id = ? AND $_active',
      whereArgs: [locationId],
      orderBy: _orderBy,
    );
    return rows.map(_fromRow).toList();
  }

  Future<List<Item>> findAll() async {
    final db = await _appDatabase.database;
    final rows = await db.query(_table, where: _active, orderBy: _orderBy);
    return rows.map(_fromRow).toList();
  }

  Future<int> count() async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $_table WHERE $_active',
    );
    return rows.single['c']! as int;
  }

  /// Newest first.
  Future<List<Item>> findRecent({required int limit}) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      _table,
      where: _active,
      orderBy: 'created_at DESC, id DESC',
      limit: limit,
    );
    return rows.map(_fromRow).toList();
  }

  Future<List<Item>> findByTag(String tagId) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT items.* FROM items
      INNER JOIN item_tags ON item_tags.item_id = items.id
      WHERE item_tags.tag_id = ? AND items.deleted_at IS NULL
      ORDER BY $_orderBy
      ''',
      [tagId],
    );
    return rows.map(_fromRow).toList();
  }

  /// Case-insensitive partial match on item names and tag names. Exact item
  /// names come first, then names starting with [query], then exact tag
  /// names, then other matches.
  ///
  /// [query] is bound as a parameter and its LIKE wildcards are escaped, so
  /// characters such as `%`, `_` or quotes are matched literally.
  /// When [tagId] is set, only items with that tag are returned.
  Future<List<Item>> search(
    String query, {
    required int limit,
    String? tagId,
    ItemStatus? status,
  }) async {
    if (query.isEmpty) {
      if (tagId == null && status == null) return const [];
      return _findFiltered(tagId: tagId, status: status, limit: limit);
    }

    final db = await _appDatabase.database;
    final escaped = _escapeLikePattern(query);
    final tagFilter = tagId == null
        ? ''
        : 'AND items.id IN (SELECT item_id FROM item_tags WHERE tag_id = ?)';
    final statusFilter = status == null ? '' : 'AND status = ?';
    final rows = await db.rawQuery(
      '''
      SELECT * FROM items
      WHERE (
        name LIKE ? ESCAPE '\\'
        OR id IN (
          SELECT item_tags.item_id FROM item_tags
          INNER JOIN tags ON tags.id = item_tags.tag_id
          WHERE tags.name LIKE ? ESCAPE '\\'
        )
      )
      $tagFilter
      $statusFilter
      AND $_active
      ORDER BY
        CASE
          WHEN name = ? THEN 0
          WHEN name LIKE ? ESCAPE '\\' THEN 1
          WHEN id IN (
            SELECT item_tags.item_id FROM item_tags
            INNER JOIN tags ON tags.id = item_tags.tag_id
            WHERE tags.name = ?
          ) THEN 2
          ELSE 3
        END,
        name,
        created_at
      LIMIT ?
      ''',
      [
        '%$escaped%',
        '%$escaped%',
        ?tagId,
        ?status?.storageValue,
        query,
        '$escaped%',
        query,
        limit,
      ],
    );
    return rows.map(_fromRow).toList();
  }

  /// Active items with [tagId] and/or [status], by name.
  Future<List<Item>> _findFiltered({
    required String? tagId,
    required ItemStatus? status,
    required int limit,
  }) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT * FROM items
      WHERE $_active
      ${tagId == null ? '' : 'AND id IN (SELECT item_id FROM item_tags WHERE tag_id = ?)'}
      ${status == null ? '' : 'AND status = ?'}
      ORDER BY $_orderBy
      LIMIT ?
      ''',
      [?tagId, ?status?.storageValue, limit],
    );
    return rows.map(_fromRow).toList();
  }

  Future<int> countWithStatus(ItemStatus status) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $_table WHERE $_active AND status = ?',
      [status.storageValue],
    );
    return rows.single['c']! as int;
  }

  /// Changes the status of an active item and records [event] in the same
  /// transaction. Returns the number of updated rows.
  Future<int> updateStatus(
    String id, {
    required ItemStatus status,
    required String? lentTo,
    required DateTime? lentUntil,
    required DateTime now,
    required ItemEventKind event,
  }) async {
    final db = await _appDatabase.database;
    return db.transaction((txn) async {
      final rows = await txn.update(
        _table,
        {
          'status': status.storageValue,
          'lent_to': lentTo,
          'lent_until': lentUntil?.millisecondsSinceEpoch,
          'updated_at': now.millisecondsSinceEpoch,
        },
        where: 'id = ? AND $_active',
        whereArgs: [id],
      );
      if (rows > 0) {
        await ItemEventLocalDataSource.insert(
          txn,
          itemId: id,
          kind: event,
          at: now,
          person: lentTo,
          until: lentUntil,
        );
      }
      return rows;
    });
  }

  static String _escapeLikePattern(String value) => value
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');

  /// Saves the editable fields of an active item. A location change is
  /// recorded in the history. Returns the number of updated rows.
  Future<int> update(Item item) async {
    final db = await _appDatabase.database;
    return db.transaction((txn) async {
      final move = await _prepareMove(txn, item.id, item.locationId);
      final rows = await txn.update(
        _table,
        {
          'name': item.name,
          'notes': item.notes,
          'location_id': item.locationId,
          'updated_at': item.updatedAt.millisecondsSinceEpoch,
        },
        where: 'id = ? AND $_active',
        whereArgs: [item.id],
      );
      if (rows > 0) await move?.call(item.updatedAt);
      return rows;
    });
  }

  /// Moves an active item and records the move. Returns the number of
  /// updated rows.
  Future<int> updateLocation(
    String id, {
    required String locationId,
    required DateTime updatedAt,
  }) async {
    final db = await _appDatabase.database;
    return db.transaction((txn) async {
      final move = await _prepareMove(txn, id, locationId);
      final rows = await txn.update(
        _table,
        {
          'location_id': locationId,
          'updated_at': updatedAt.millisecondsSinceEpoch,
        },
        where: 'id = ? AND $_active',
        whereArgs: [id],
      );
      if (rows > 0) await move?.call(updatedAt);
      return rows;
    });
  }

  /// Reads both paths before the update, so the event shows where the item
  /// came from. Returns null when the location does not change.
  Future<Future<void> Function(DateTime at)?> _prepareMove(
    Transaction txn,
    String id,
    String newLocationId,
  ) async {
    final rows = await txn.query(
      _table,
      columns: ['location_id'],
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isEmpty) return null;
    final oldLocationId = rows.single['location_id']! as String;
    if (oldLocationId == newLocationId) return null;
    final fromPath = await ItemEventLocalDataSource.locationPathText(
      txn,
      oldLocationId,
    );
    final toPath = await ItemEventLocalDataSource.locationPathText(
      txn,
      newLocationId,
    );
    return (at) => ItemEventLocalDataSource.insert(
      txn,
      itemId: id,
      kind: ItemEventKind.moved,
      at: at,
      fromPath: fromPath,
      toPath: toPath,
    );
  }

  /// Moves an active item to the trash ([deletedAt] set) or restores a
  /// trashed one ([deletedAt] null), recording it in the history. Returns
  /// the number of updated rows.
  Future<int> setTrashed(
    String id, {
    required DateTime? deletedAt,
    required DateTime now,
  }) async {
    final db = await _appDatabase.database;
    return db.transaction((txn) async {
      final rows = await txn.update(
        _table,
        {'deleted_at': deletedAt?.millisecondsSinceEpoch},
        where: deletedAt == null
            ? 'id = ? AND deleted_at IS NOT NULL'
            : 'id = ? AND $_active',
        whereArgs: [id],
      );
      if (rows > 0) {
        await ItemEventLocalDataSource.insert(
          txn,
          itemId: id,
          kind: deletedAt == null
              ? ItemEventKind.restored
              : ItemEventKind.trashed,
          at: now,
        );
      }
      return rows;
    });
  }

  /// Trashed items, most recently trashed first.
  Future<List<Item>> findTrashed() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      _table,
      where: 'deleted_at IS NOT NULL',
      orderBy: 'deleted_at DESC, name',
    );
    return rows.map(_fromRow).toList();
  }

  /// Ids of items trashed before [cutoff].
  Future<List<String>> findTrashedIdsBefore(DateTime cutoff) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      _table,
      columns: ['id'],
      where: 'deleted_at IS NOT NULL AND deleted_at < ?',
      whereArgs: [cutoff.millisecondsSinceEpoch],
    );
    return [for (final row in rows) row['id']! as String];
  }

  /// Ids of every item in the database, trashed or not.
  Future<Set<String>> findAllIds() async {
    final db = await _appDatabase.database;
    final rows = await db.query(_table, columns: ['id']);
    return {for (final row in rows) row['id']! as String};
  }

  /// Sets or clears (null) the photo reference. Returns the number of
  /// updated rows.
  Future<int> updatePhotoPath(
    String id, {
    required String? photoPath,
    required DateTime updatedAt,
  }) async {
    final db = await _appDatabase.database;
    return db.update(
      _table,
      {'photo_path': photoPath, 'updated_at': updatedAt.millisecondsSinceEpoch},
      where: 'id = ? AND $_active',
      whereArgs: [id],
    );
  }

  /// Deletes the row for good (with its reminders, tags, photos and
  /// history). Returns the number of deleted rows.
  Future<int> delete(String id) async {
    final db = await _appDatabase.database;
    return db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  static Map<String, Object?> _toRow(Item item) => {
    'id': item.id,
    'name': item.name,
    'notes': item.notes,
    'location_id': item.locationId,
    'photo_path': item.photoPath,
    'created_at': item.createdAt.millisecondsSinceEpoch,
    'updated_at': item.updatedAt.millisecondsSinceEpoch,
    'status': item.status.storageValue,
    'lent_to': item.lentTo,
    'lent_until': item.lentUntil?.millisecondsSinceEpoch,
    'deleted_at': item.deletedAt?.millisecondsSinceEpoch,
  };

  static Item _fromRow(Map<String, Object?> row) => Item(
    id: row['id']! as String,
    name: row['name']! as String,
    notes: row['notes'] as String?,
    locationId: row['location_id']! as String,
    photoPath: row['photo_path'] as String?,
    createdAt: _readTimestamp(row['created_at']),
    updatedAt: _readTimestamp(row['updated_at']),
    status: ItemStatus.parse(row['status'] as String?),
    lentTo: row['lent_to'] as String?,
    lentUntil: _readOptionalTimestamp(row['lent_until']),
    deletedAt: _readOptionalTimestamp(row['deleted_at']),
  );

  static DateTime? _readOptionalTimestamp(Object? value) =>
      value == null ? null : _readTimestamp(value);

  static DateTime _readTimestamp(Object? value) =>
      DateTime.fromMillisecondsSinceEpoch(value! as int, isUtc: true);
}
