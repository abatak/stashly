import '../../../../core/database/app_database.dart';
import '../../domain/entities/reminder.dart';

/// SQLite access for the `reminders` table. Throws sqflite exceptions;
/// the repository translates them into failures.
class ReminderLocalDataSource {
  ReminderLocalDataSource(this._appDatabase);

  final AppDatabase _appDatabase;

  static const String _table = 'reminders';
  static const String _orderBy = 'scheduled_at, id';

  /// Returns the new reminder's ID.
  Future<int> insert({
    required String itemId,
    required DateTime scheduledAt,
    required String? message,
    required DateTime createdAt,
  }) async {
    final db = await _appDatabase.database;
    return db.insert(_table, {
      'item_id': itemId,
      'scheduled_at': scheduledAt.millisecondsSinceEpoch,
      'message': message,
      'created_at': createdAt.millisecondsSinceEpoch,
    });
  }

  Future<Reminder?> findById(int id) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      _table,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  Future<List<Reminder>> findByItem(String itemId) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      _table,
      where: 'item_id = ?',
      whereArgs: [itemId],
      orderBy: _orderBy,
    );
    return rows.map(_fromRow).toList();
  }

  Future<List<Reminder>> findScheduledAfter(DateTime time) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      _table,
      where: 'scheduled_at > ?',
      whereArgs: [time.millisecondsSinceEpoch],
      orderBy: _orderBy,
    );
    return rows.map(_fromRow).toList();
  }

  Future<int> countScheduledAfter(DateTime time) async {
    final db = await _appDatabase.database;
    final rows = await db.rawQuery(
      '''
      SELECT COUNT(*) AS c FROM $_table
      INNER JOIN items ON items.id = $_table.item_id
      WHERE scheduled_at > ? AND items.deleted_at IS NULL
      ''',
      [time.millisecondsSinceEpoch],
    );
    return rows.single['c']! as int;
  }

  /// Returns the number of updated rows.
  Future<int> update(
    int id, {
    required DateTime scheduledAt,
    required String? message,
  }) async {
    final db = await _appDatabase.database;
    return db.update(
      _table,
      {'scheduled_at': scheduledAt.millisecondsSinceEpoch, 'message': message},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Returns the number of deleted rows.
  Future<int> delete(int id) async {
    final db = await _appDatabase.database;
    return db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  static Reminder _fromRow(Map<String, Object?> row) => Reminder(
    id: row['id']! as int,
    itemId: row['item_id']! as String,
    scheduledAt: _readTimestamp(row['scheduled_at']),
    message: row['message'] as String?,
    createdAt: _readTimestamp(row['created_at']),
  );

  static DateTime _readTimestamp(Object? value) =>
      DateTime.fromMillisecondsSinceEpoch(value! as int, isUtc: true);
}
