import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/item_photo.dart';

/// SQLite access for `item_photos`, an item's ordered photos.
///
/// Every change also updates `items.photo_path` to the cover (position 0)
/// in the same transaction, so lists can show it without another query.
/// Changes to trashed or missing items update nothing and return null/0.
class ItemGalleryLocalDataSource {
  ItemGalleryLocalDataSource(this._appDatabase);

  final AppDatabase _appDatabase;

  static const String _table = 'item_photos';

  Future<List<ItemPhoto>> findForItem(String itemId) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      _table,
      where: 'item_id = ?',
      whereArgs: [itemId],
      orderBy: 'position, created_at',
    );
    return rows.map(_fromRow).toList();
  }

  Future<int> count(String itemId) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $_table WHERE item_id = ?',
      [itemId],
    );
    return rows.single['c']! as int;
  }

  /// Adds [photo] after the existing ones. Returns false when the item is
  /// gone or in the trash.
  Future<bool> append(ItemPhoto photo) async {
    final db = await _appDatabase.database;
    return db.transaction((txn) async {
      final next = await txn.rawQuery(
        'SELECT COALESCE(MAX(position) + 1, 0) AS p FROM $_table '
        'WHERE item_id = ?',
        [photo.itemId],
      );
      await txn.insert(
        _table,
        _toRow(photo, position: next.single['p']! as int),
      );
      return _syncCover(txn, photo.itemId, photo.createdAt);
    });
  }

  /// Puts [photo] in place of the cover, or adds it as the cover when there
  /// is none. Returns the replaced path ('' when there was none), or null
  /// when the item is gone or in the trash.
  Future<String?> replaceCover(ItemPhoto photo) async {
    final db = await _appDatabase.database;
    return db.transaction((txn) async {
      final covers = await txn.query(
        _table,
        where: 'item_id = ? AND position = 0',
        whereArgs: [photo.itemId],
      );
      var replaced = '';
      if (covers.isEmpty) {
        await txn.insert(_table, _toRow(photo, position: 0));
      } else {
        replaced = covers.single['path']! as String;
        await txn.update(
          _table,
          {'path': photo.path, 'created_at': _ms(photo.createdAt)},
          where: 'id = ?',
          whereArgs: [covers.single['id']],
        );
      }
      if (!await _syncCover(txn, photo.itemId, photo.createdAt)) return null;
      return replaced;
    });
  }

  /// Deletes the photo [photoId] (or the cover when null) of [itemId] and
  /// closes the gap. Returns the deleted path, or null when nothing was
  /// deleted.
  Future<String?> remove(
    String itemId, {
    String? photoId,
    required DateTime now,
  }) async {
    final db = await _appDatabase.database;
    try {
      return await db.transaction((txn) async {
        final rows = await txn.query(
          _table,
          where: photoId == null
              ? 'item_id = ? AND position = 0'
              : 'item_id = ? AND id = ?',
          whereArgs: [itemId, ?photoId],
        );
        if (rows.isEmpty) return null;
        final row = rows.single;
        await txn.delete(_table, where: 'id = ?', whereArgs: [row['id']]);
        await txn.rawUpdate(
          'UPDATE $_table SET position = position - 1 '
          'WHERE item_id = ? AND position > ?',
          [itemId, row['position']],
        );
        if (!await _syncCover(txn, itemId, now)) {
          throw const _ItemUnavailable(); // Trashed: roll the delete back.
        }
        return row['path']! as String;
      });
    } on _ItemUnavailable {
      return null;
    }
  }

  /// Makes [photoId] the cover; the photos before it move down one place.
  /// Returns false when the photo or item is gone.
  Future<bool> makeCover(
    String itemId,
    String photoId, {
    required DateTime now,
  }) async {
    final db = await _appDatabase.database;
    return db.transaction((txn) async {
      final rows = await txn.query(
        _table,
        columns: ['position'],
        where: 'item_id = ? AND id = ?',
        whereArgs: [itemId, photoId],
      );
      if (rows.isEmpty) return false;
      final position = rows.single['position']! as int;
      await txn.rawUpdate(
        'UPDATE $_table SET position = position + 1 '
        'WHERE item_id = ? AND position < ?',
        [itemId, position],
      );
      await txn.update(
        _table,
        {'position': 0},
        where: 'id = ?',
        whereArgs: [photoId],
      );
      return _syncCover(txn, itemId, now);
    });
  }

  /// Copies the cover's path into `items.photo_path`. False when the item
  /// is missing or trashed, so the caller can roll back.
  static Future<bool> _syncCover(
    Transaction txn,
    String itemId,
    DateTime updatedAt,
  ) async {
    final updated = await txn.rawUpdate(
      '''
      UPDATE items SET
        photo_path = (
          SELECT path FROM $_table WHERE item_id = ?
          ORDER BY position, created_at LIMIT 1
        ),
        updated_at = ?
      WHERE id = ? AND deleted_at IS NULL
      ''',
      [itemId, _ms(updatedAt), itemId],
    );
    return updated > 0;
  }

  static int _ms(DateTime time) => time.millisecondsSinceEpoch;

  static Map<String, Object?> _toRow(
    ItemPhoto photo, {
    required int position,
  }) => {
    'id': photo.id,
    'item_id': photo.itemId,
    'path': photo.path,
    'position': position,
    'created_at': _ms(photo.createdAt),
  };

  static ItemPhoto _fromRow(Map<String, Object?> row) => ItemPhoto(
    id: row['id']! as String,
    itemId: row['item_id']! as String,
    path: row['path']! as String,
    position: row['position']! as int,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      row['created_at']! as int,
      isUtc: true,
    ),
  );
}

/// Thrown inside a transaction to roll it back when the item is trashed.
class _ItemUnavailable implements Exception {
  const _ItemUnavailable();
}
