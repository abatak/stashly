import '../../../../core/database/app_database.dart';
import '../../domain/entities/location.dart';
import '../../domain/entities/location_contents.dart';
import '../../domain/entities/location_summary.dart';

/// SQLite access for the `locations` table. Throws sqflite exceptions;
/// the repository translates them into failures.
class LocationLocalDataSource {
  LocationLocalDataSource(this._appDatabase);

  final AppDatabase _appDatabase;

  static const String _table = 'locations';
  static const String _orderBy = 'name, created_at';

  /// Stops path traversal even if corrupted data ever contained a cycle.
  static const int _maxPathDepth = 64;

  Future<void> insert(Location location) async {
    final db = await _appDatabase.database;
    await db.insert(_table, _toRow(location));
  }

  Future<Location?> findById(String id) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      _table,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  Future<List<Location>> findChildren(String? parentId) async {
    final db = await _appDatabase.database;
    final rows = parentId == null
        ? await db.query(_table, where: 'parent_id IS NULL', orderBy: _orderBy)
        : await db.query(
            _table,
            where: 'parent_id = ?',
            whereArgs: [parentId],
            orderBy: _orderBy,
          );
    return rows.map(_fromRow).toList();
  }

  Future<List<Location>> findAll() async {
    final db = await _appDatabase.database;
    final rows = await db.query(_table, orderBy: _orderBy);
    return rows.map(_fromRow).toList();
  }

  Future<int> count() async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM $_table');
    return rows.single['c']! as int;
  }

  Future<List<Location>> findPath(String id) async =>
      (await findPaths({id}))[id] ?? const [];

  /// Paths from the root down to each of [ids], resolved with one query.
  /// Ids that do not exist are left out of the result.
  Future<Map<String, List<Location>>> findPaths(Set<String> ids) async {
    if (ids.isEmpty) return const {};

    final db = await _appDatabase.database;
    final placeholders = List.filled(ids.length, '?').join(', ');
    final rows = await db.rawQuery('''
      WITH RECURSIVE ancestors
        (id, name, parent_id, created_at, updated_at, depth)
      AS (
        SELECT id, name, parent_id, created_at, updated_at, 0
        FROM locations WHERE id IN ($placeholders)
        UNION
        SELECT l.id, l.name, l.parent_id, l.created_at, l.updated_at,
               a.depth + 1
        FROM locations l
        JOIN ancestors a ON l.id = a.parent_id
        WHERE a.depth < $_maxPathDepth
      )
      SELECT DISTINCT id, name, parent_id, created_at, updated_at
      FROM ancestors
      ''', ids.toList());

    final byId = {for (final row in rows) row['id']! as String: _fromRow(row)};
    return {
      for (final id in ids)
        if (byId.containsKey(id)) id: _pathTo(id, byId),
    };
  }

  static List<Location> _pathTo(String id, Map<String, Location> byId) {
    final path = <Location>[];
    String? nextId = id;
    while (nextId != null && path.length <= _maxPathDepth) {
      final location = byId[nextId];
      if (location == null) break;
      path.add(location);
      nextId = location.parentId;
    }
    return path.reversed.toList();
  }

  /// The children of [parentId] (root locations when null) with the items
  /// anywhere inside each and their direct sub-locations, in one query.
  Future<List<LocationSummary>> findChildSummaries(String? parentId) async {
    final db = await _appDatabase.database;
    final parentFilter = parentId == null
        ? 'parent_id IS NULL'
        : 'parent_id = ?';
    final args = [?parentId, ?parentId];
    final rows = await db.rawQuery('''
      WITH RECURSIVE tree (top_id, id, depth) AS (
        SELECT id, id, 0 FROM locations WHERE $parentFilter
        UNION ALL
        SELECT t.top_id, l.id, t.depth + 1
        FROM locations l JOIN tree t ON l.parent_id = t.id
        WHERE t.depth < $_maxPathDepth
      )
      SELECT l.id, l.name, l.parent_id, l.created_at, l.updated_at,
        (SELECT COUNT(*) FROM locations c WHERE c.parent_id = l.id)
          AS child_count,
        (SELECT COUNT(*) FROM items i JOIN tree t ON i.location_id = t.id
          WHERE t.top_id = l.id AND i.deleted_at IS NULL) AS item_count
      FROM locations l
      WHERE $parentFilter
      ORDER BY $_orderBy
      ''', args);
    return [
      for (final row in rows)
        LocationSummary(
          location: _fromRow(row),
          itemCount: row['item_count']! as int,
          childCount: row['child_count']! as int,
        ),
    ];
  }

  Future<LocationContents> countContents(String id) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        (SELECT COUNT(*) FROM locations WHERE parent_id = ?) AS child_count,
        (SELECT COUNT(*) FROM items
          WHERE location_id = ? AND deleted_at IS NULL) AS item_count,
        (SELECT COUNT(*) FROM items
          WHERE location_id = ? AND deleted_at IS NOT NULL) AS trashed_count
      ''',
      [id, id, id],
    );
    final row = rows.single;
    return LocationContents(
      childLocationCount: row['child_count']! as int,
      itemCount: row['item_count']! as int,
      trashedItemCount: row['trashed_count']! as int,
    );
  }

  /// Returns the number of updated rows.
  Future<int> update(Location location) async {
    final db = await _appDatabase.database;
    return db.update(
      _table,
      {
        'name': location.name,
        'parent_id': location.parentId,
        'updated_at': location.updatedAt.millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [location.id],
    );
  }

  /// Deletes the location together with any trashed items still stored in
  /// it (they could not be restored without it). Active items and
  /// sub-locations still block the delete. Returns the number of deleted
  /// locations.
  Future<int> delete(String id) async {
    final db = await _appDatabase.database;
    return db.transaction((txn) async {
      await txn.delete(
        'items',
        where: 'location_id = ? AND deleted_at IS NOT NULL',
        whereArgs: [id],
      );
      return txn.delete(_table, where: 'id = ?', whereArgs: [id]);
    });
  }

  /// Whether [locationId] is [candidateParentId] itself or one of its
  /// ancestors, i.e. whether the move would create a cycle.
  Future<bool> isSelfOrAncestor({
    required String locationId,
    required String candidateParentId,
  }) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      WITH RECURSIVE chain (id) AS (
        SELECT ?
        UNION
        SELECT l.parent_id FROM locations l
        JOIN chain c ON l.id = c.id
        WHERE l.parent_id IS NOT NULL
      )
      SELECT 1 FROM chain WHERE id = ? LIMIT 1
      ''',
      [candidateParentId, locationId],
    );
    return rows.isNotEmpty;
  }

  static Map<String, Object?> _toRow(Location location) => {
    'id': location.id,
    'name': location.name,
    'parent_id': location.parentId,
    'created_at': location.createdAt.millisecondsSinceEpoch,
    'updated_at': location.updatedAt.millisecondsSinceEpoch,
  };

  static Location _fromRow(Map<String, Object?> row) => Location(
    id: row['id']! as String,
    name: row['name']! as String,
    parentId: row['parent_id'] as String?,
    createdAt: _readTimestamp(row['created_at']),
    updatedAt: _readTimestamp(row['updated_at']),
  );

  static DateTime _readTimestamp(Object? value) =>
      DateTime.fromMillisecondsSinceEpoch(value! as int, isUtc: true);
}
