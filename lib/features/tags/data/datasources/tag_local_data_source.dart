import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/tag.dart';
import '../../domain/entities/tag_usage.dart';

/// SQLite access for `tags` and `item_tags`. Throws sqflite exceptions;
/// the repository translates them into failures.
class TagLocalDataSource {
  TagLocalDataSource(this._appDatabase);

  final AppDatabase _appDatabase;

  static const String _tags = 'tags';
  static const String _itemTags = 'item_tags';

  Future<void> insertTag(Tag tag) async {
    final db = await _appDatabase.database;
    await db.insert(_tags, {
      'id': tag.id,
      'name': tag.name,
      'created_at': tag.createdAt.millisecondsSinceEpoch,
    });
  }

  Future<Tag?> findById(String id) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      _tags,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  Future<Tag?> findByName(String name) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      _tags,
      where: 'name = ?',
      whereArgs: [name],
      limit: 1,
    );
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  Future<List<Tag>> findAll() async {
    final db = await _appDatabase.database;
    // Tags used only by trashed items are hidden until the item returns.
    final rows = await db.rawQuery('''
      SELECT * FROM $_tags WHERE id IN (
        SELECT item_tags.tag_id FROM item_tags
        INNER JOIN items ON items.id = item_tags.item_id
        WHERE items.deleted_at IS NULL
      )
      ORDER BY name, created_at
    ''');
    return rows.map(_fromRow).toList();
  }

  /// Tags in use with their item counts, most used first.
  Future<List<TagUsage>> findUsage({required int limit}) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT t.id, t.name, t.created_at, COUNT(*) AS item_count
      FROM $_tags t
      INNER JOIN item_tags it ON it.tag_id = t.id
      INNER JOIN items i ON i.id = it.item_id
      WHERE i.deleted_at IS NULL
      GROUP BY t.id
      ORDER BY item_count DESC, t.name
      LIMIT ?
      ''',
      [limit],
    );
    return [
      for (final row in rows)
        TagUsage(tag: _fromRow(row), itemCount: row['item_count']! as int),
    ];
  }

  Future<List<Tag>> findForItem(String itemId) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT t.id, t.name, t.created_at
      FROM tags t
      INNER JOIN item_tags it ON it.tag_id = t.id
      WHERE it.item_id = ?
      ORDER BY t.name, t.created_at
      ''',
      [itemId],
    );
    return rows.map(_fromRow).toList();
  }

  Future<Map<String, List<Tag>>> findForItems(Set<String> itemIds) async {
    if (itemIds.isEmpty) return const {};

    final db = await _appDatabase.database;
    final placeholders = List.filled(itemIds.length, '?').join(', ');
    final rows = await db.rawQuery('''
      SELECT it.item_id, t.id, t.name, t.created_at
      FROM item_tags it
      INNER JOIN tags t ON t.id = it.tag_id
      WHERE it.item_id IN ($placeholders)
      ORDER BY t.name, t.created_at
      ''', itemIds.toList());

    final result = <String, List<Tag>>{};
    for (final row in rows) {
      final itemId = row['item_id']! as String;
      result.putIfAbsent(itemId, () => []).add(_fromRow(row));
    }
    return result;
  }

  Future<void> replaceItemTags(String itemId, List<String> tagIds) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      final existing = await txn.query(
        _itemTags,
        columns: ['tag_id'],
        where: 'item_id = ?',
        whereArgs: [itemId],
      );
      final current = {for (final row in existing) row['tag_id']! as String};
      final desired = tagIds.toSet();
      // Only unassign tags that are actually leaving. Deleting every row
      // would fire trg_delete_unused_tags and drop tags we are about to
      // keep, then the re-insert would fail the foreign key check.
      for (final tagId in current.difference(desired)) {
        await txn.delete(
          _itemTags,
          where: 'item_id = ? AND tag_id = ?',
          whereArgs: [itemId, tagId],
        );
      }
      for (final tagId in desired.difference(current)) {
        await txn.insert(_itemTags, {'item_id': itemId, 'tag_id': tagId});
      }
    });
  }

  Future<void> addItemTag(String itemId, String tagId) async {
    final db = await _appDatabase.database;
    await db.insert(_itemTags, {
      'item_id': itemId,
      'tag_id': tagId,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> removeItemTag(String itemId, String tagId) async {
    final db = await _appDatabase.database;
    await db.delete(
      _itemTags,
      where: 'item_id = ? AND tag_id = ?',
      whereArgs: [itemId, tagId],
    );
  }

  static Tag _fromRow(Map<String, Object?> row) => Tag(
    id: row['id']! as String,
    name: row['name']! as String,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      row['created_at']! as int,
      isUtc: true,
    ),
  );
}
