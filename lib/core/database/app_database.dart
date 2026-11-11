import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite/sqflite.dart' as sqflite show databaseFactory;

import 'database_migrations.dart';

/// Owns the local SQLite connection: opening, versioning and migrations.
///
/// This is the only place that opens sqflite databases. Local data sources
/// take an [AppDatabase] and run their SQL against [database].
class AppDatabase {
  /// [path] and [databaseFactory] default to the app's on-device database;
  /// tests pass an in-memory path and an FFI factory instead.
  AppDatabase({this._path, DatabaseFactory? databaseFactory})
    : _factory = databaseFactory ?? sqflite.databaseFactory;

  static const String defaultFileName = 'stashly.db';
  static const int schemaVersion = DatabaseMigrations.currentVersion;

  final String? _path;
  final DatabaseFactory _factory;

  Database? _database;
  Future<Database>? _opening;

  /// Opens the database on first use and reuses the connection afterwards.
  Future<Database> get database async {
    final open = _database;
    if (open != null && open.isOpen) return open;
    return _opening ??= _open();
  }

  /// Where the database file lives on this device.
  Future<String> filePath() async =>
      _path ?? p.join(await _factory.getDatabasesPath(), defaultFileName);

  Future<Database> _open() async {
    try {
      final database = await _factory.openDatabase(
        await filePath(),
        options: OpenDatabaseOptions(
          version: schemaVersion,
          onConfigure: _onConfigure,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
          onDowngrade: _onDowngrade,
        ),
      );
      _database = database;
      return database;
    } finally {
      _opening = null;
    }
  }

  /// Closes the connection; the next use of [database] opens it again.
  /// Waits for an open in progress so it is not left behind half-open.
  Future<void> close() async {
    final opening = _opening;
    if (opening != null) {
      try {
        await opening;
      } on Object {
        // Opening failed, so there is nothing to close.
      }
    }
    await _database?.close();
    _database = null;
  }

  /// Opens another database file read-only, for example a backup about to
  /// be restored, runs [body] on it and closes it again.
  Future<T> inspectFile<T>(
    String path,
    Future<T> Function(Database db) body,
  ) async {
    final db = await _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
    );
    try {
      return await body(db);
    } finally {
      await db.close();
    }
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
    // Write-ahead logging: saves no longer rewrite a rollback journal, and
    // reads are not blocked while a save runs. Closing the database folds
    // the log back into the main file, so backups copy a complete file.
    // PRAGMAs that return a row must go through rawQuery on Android.
    await db.rawQuery('PRAGMA journal_mode = WAL');
  }

  Future<void> _onCreate(Database db, int version) {
    return DatabaseMigrations.run(
      db,
      from: DatabaseMigrations.baselineVersion,
      to: version,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) {
    return DatabaseMigrations.run(db, from: oldVersion, to: newVersion);
  }

  Future<void> _onDowngrade(Database db, int oldVersion, int newVersion) async {
    // Deleting the database would destroy user data, so downgrades must fail.
    throw StateError(
      'Local database version $oldVersion is newer than the supported '
      'version $newVersion.',
    );
  }
}
