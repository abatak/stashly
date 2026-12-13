import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../models/move.dart';

/// A box to insert: its id, number and name are chosen by the repository.
typedef NewBox = ({String id, int number, String name});

/// Why [MoveLocalDataSource.addBoxes] added nothing.
enum AddBoxesResult { added, moveMissing, tooMany }

/// SQL for moves. A move is a top-level place with `is_move = 1`; its boxes
/// are the places inside it with a `box_number`.
class MoveLocalDataSource {
  MoveLocalDataSource(this._database);

  final AppDatabase _database;

  // Boxes with their active item counts and the move's totals.
  static const String _moveSql = '''
    SELECT m.id, m.name, m.created_at,
      (SELECT COUNT(*) FROM locations b WHERE b.parent_id = m.id
         AND b.box_number IS NOT NULL) AS box_count,
      (SELECT COUNT(*) FROM locations b WHERE b.parent_id = m.id
         AND b.box_number IS NOT NULL AND b.unpacked_at IS NOT NULL)
         AS unpacked_count,
      (SELECT COUNT(*) FROM items i JOIN locations b ON i.location_id = b.id
         WHERE b.parent_id = m.id AND i.deleted_at IS NULL) AS item_count
    FROM locations m
    WHERE m.is_move = 1
  ''';

  Future<List<Move>> findMoves() async {
    final db = await _database.database;
    final rows = await db.rawQuery('$_moveSql ORDER BY m.created_at DESC');
    return rows.map(_moveFrom).toList();
  }

  Future<Move?> findMove(String moveId) async {
    final db = await _database.database;
    final rows = await db.rawQuery('$_moveSql AND m.id = ?', [moveId]);
    return rows.isEmpty ? null : _moveFrom(rows.single);
  }

  /// The move and its first boxes, in one transaction.
  Future<void> insertMove({
    required String id,
    required String name,
    required int now,
    required List<NewBox> boxes,
  }) async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.insert('locations', {
        'id': id,
        'name': name,
        'parent_id': null,
        'is_move': 1,
        'created_at': now,
        'updated_at': now,
      });
      await _insertBoxes(txn, id, boxes, now);
    });
  }

  /// Adds [count] boxes numbered after the move's last box, unless the move
  /// is gone or would then have more than [maxTotal] boxes.
  Future<AddBoxesResult> addBoxes(
    String moveId, {
    required int count,
    required int maxTotal,
    required int now,
    required NewBox Function(int number) newBox,
  }) async {
    final db = await _database.database;
    return db.transaction((txn) async {
      final move = await txn.query(
        'locations',
        columns: ['id'],
        where: 'id = ? AND is_move = 1',
        whereArgs: [moveId],
      );
      if (move.isEmpty) return AddBoxesResult.moveMissing;
      final row = (await txn.rawQuery(
        'SELECT COUNT(*) AS total, MAX(box_number) AS last FROM locations '
        'WHERE parent_id = ? AND box_number IS NOT NULL',
        [moveId],
      )).single;
      final total = row['total']! as int;
      if (total + count > maxTotal) return AddBoxesResult.tooMany;
      final last = row['last'] as int? ?? 0;
      await _insertBoxes(txn, moveId, [
        for (var number = last + 1; number <= last + count; number++)
          newBox(number),
      ], now);
      return AddBoxesResult.added;
    });
  }

  Future<List<MoveBox>> findBoxes(String moveId) async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      '''
      SELECT b.id, b.name, b.box_number, b.unpacked_at,
        (SELECT COUNT(*) FROM items i WHERE i.location_id = b.id
           AND i.deleted_at IS NULL) AS item_count,
        EXISTS (SELECT 1 FROM locations c WHERE c.parent_id = b.id)
           AS has_places
      FROM locations b
      WHERE b.parent_id = ? AND b.box_number IS NOT NULL
      ORDER BY b.box_number
      ''',
      [moveId],
    );
    return [
      for (final row in rows)
        MoveBox(
          id: row['id']! as String,
          number: row['box_number']! as int,
          name: row['name']! as String,
          itemCount: row['item_count']! as int,
          hasPlaces: row['has_places'] == 1,
          unpackedAt: switch (row['unpacked_at']) {
            final int millis => DateTime.fromMillisecondsSinceEpoch(
              millis,
              isUtc: true,
            ),
            _ => null,
          },
        ),
    ];
  }

  /// Number of boxes changed: 0 when [boxId] is not a box.
  Future<int> setUnpackedAt(
    String boxId,
    int? unpackedAt, {
    required int now,
  }) async {
    final db = await _database.database;
    return db.update(
      'locations',
      {'unpacked_at': unpackedAt, 'updated_at': now},
      where: 'id = ? AND box_number IS NOT NULL',
      whereArgs: [boxId],
    );
  }

  /// Deletes the move's unpacked boxes that hold nothing, and the move too
  /// once it is empty. Returns how many boxes went.
  Future<int> removeEmptyUnpackedBoxes(String moveId) async {
    final db = await _database.database;
    return db.transaction((txn) async {
      // Empty: no sub-places and no items that are not in the trash.
      final boxes = await txn.rawQuery(
        '''
        SELECT b.id FROM locations b
        WHERE b.parent_id = ? AND b.box_number IS NOT NULL
          AND b.unpacked_at IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM locations c WHERE c.parent_id = b.id)
          AND NOT EXISTS (SELECT 1 FROM items i WHERE i.location_id = b.id
                            AND i.deleted_at IS NULL)
        ''',
        [moveId],
      );
      for (final box in boxes) {
        await _deleteEmptyPlace(txn, box['id']! as String);
      }
      final left = Sqflite.firstIntValue(
        await txn.rawQuery(
          'SELECT (SELECT COUNT(*) FROM locations WHERE parent_id = ?) + '
          '(SELECT COUNT(*) FROM items WHERE location_id = ? '
          'AND deleted_at IS NULL)',
          [moveId, moveId],
        ),
      );
      if (left == 0) await _deleteEmptyPlace(txn, moveId);
      return boxes.length;
    });
  }

  /// Trashed items in an empty place are deleted with it, as when a place
  /// is deleted in Places; their photo files go at the next startup.
  Future<void> _deleteEmptyPlace(Transaction txn, String id) async {
    await txn.delete(
      'items',
      where: 'location_id = ? AND deleted_at IS NOT NULL',
      whereArgs: [id],
    );
    await txn.delete('locations', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> _insertBoxes(
    Transaction txn,
    String moveId,
    List<NewBox> boxes,
    int now,
  ) async {
    for (final box in boxes) {
      await txn.insert('locations', {
        'id': box.id,
        'name': await _freeName(txn, moveId, box.name),
        'parent_id': moveId,
        'box_number': box.number,
        'created_at': now,
        'updated_at': now,
      });
    }
  }

  /// [name], or "name (2)", "name (3)"... when a place in the move already
  /// has it (for example one the user added by hand), since names are
  /// unique among siblings.
  Future<String> _freeName(Transaction txn, String moveId, String name) async {
    var candidate = name;
    for (var copy = 2; ; copy++) {
      final taken = await txn.query(
        'locations',
        columns: ['id'],
        where: 'parent_id = ? AND name = ?',
        whereArgs: [moveId, candidate],
        limit: 1,
      );
      if (taken.isEmpty) return candidate;
      candidate = '$name ($copy)';
    }
  }

  Move _moveFrom(Map<String, Object?> row) => Move(
    id: row['id']! as String,
    name: row['name']! as String,
    boxCount: row['box_count']! as int,
    unpackedCount: row['unpacked_count']! as int,
    itemCount: row['item_count']! as int,
  );
}
