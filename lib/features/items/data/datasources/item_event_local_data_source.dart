import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/item_activity.dart';
import '../../domain/entities/item_event.dart';

/// SQLite access for `item_events`, the item history.
///
/// Events are written by the item data sources inside the same transaction
/// as the change they describe, using [insert].
class ItemEventLocalDataSource {
  ItemEventLocalDataSource(this._appDatabase);

  final AppDatabase _appDatabase;

  static const String _table = 'item_events';
  static const int _maxPathDepth = 64;

  /// Newest first. [limit] caps the number of events returned.
  Future<List<ItemEvent>> findForItem(String itemId, {int? limit}) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      _table,
      where: 'item_id = ?',
      whereArgs: [itemId],
      orderBy: 'at DESC, id DESC',
      limit: limit,
    );
    return [for (final row in rows) ?_fromRow(row)];
  }

  /// The newest events across all items, newest first, with item names.
  Future<List<ItemActivity>> findRecent({required int limit}) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT e.id, e.item_id, e.kind, e.detail, e.at,
             i.name AS item_name, i.deleted_at AS item_deleted_at
      FROM $_table e JOIN items i ON i.id = e.item_id
      ORDER BY e.at DESC, e.id DESC
      LIMIT ?
      ''',
      [limit],
    );
    return [
      for (final row in rows)
        if (_fromRow(row) case final event?)
          ItemActivity(
            event: event,
            itemName: row['item_name']! as String,
            isTrashed: row['item_deleted_at'] != null,
          ),
    ];
  }

  static Future<void> insert(
    DatabaseExecutor db, {
    required String itemId,
    required ItemEventKind kind,
    required DateTime at,
    String? fromPath,
    String? toPath,
    String? person,
    DateTime? until,
  }) async {
    final detail = <String, Object>{
      'from': ?fromPath,
      'to': ?toPath,
      'person': ?person,
      'until': ?until?.millisecondsSinceEpoch,
    };
    await db.insert(_table, {
      'item_id': itemId,
      'kind': kind.name,
      'detail': detail.isEmpty ? null : jsonEncode(detail),
      'at': at.millisecondsSinceEpoch,
    });
  }

  /// "Home → Garage → Shelf" for [locationId], or null when it is gone.
  static Future<String?> locationPathText(
    DatabaseExecutor db,
    String locationId,
  ) async {
    final rows = await db.rawQuery(
      '''
      WITH RECURSIVE chain(id, name, parent_id, depth) AS (
        SELECT id, name, parent_id, 0 FROM locations WHERE id = ?
        UNION ALL
        SELECT l.id, l.name, l.parent_id, chain.depth + 1
        FROM locations l JOIN chain ON l.id = chain.parent_id
        WHERE chain.depth < $_maxPathDepth
      )
      SELECT name FROM chain ORDER BY depth DESC
      ''',
      [locationId],
    );
    if (rows.isEmpty) return null;
    return rows.map((row) => row['name']! as String).join(' → ');
  }

  static ItemEvent? _fromRow(Map<String, Object?> row) {
    final kind = ItemEventKind.parse(row['kind']! as String);
    if (kind == null) return null;
    final detailText = row['detail'] as String?;
    final detail = detailText == null
        ? const <String, Object?>{}
        : jsonDecode(detailText) as Map<String, Object?>;
    final until = detail['until'] as int?;
    return ItemEvent(
      id: row['id']! as int,
      itemId: row['item_id']! as String,
      kind: kind,
      at: DateTime.fromMillisecondsSinceEpoch(row['at']! as int, isUtc: true),
      fromPath: detail['from'] as String?,
      toPath: detail['to'] as String?,
      person: detail['person'] as String?,
      until: until == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(until, isUtc: true),
    );
  }
}
