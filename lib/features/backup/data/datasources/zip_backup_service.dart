import 'dart:developer' as developer;
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/utils/record_metadata.dart';
import '../../../../core/errors/failures.dart';
import '../../../reminders/data/repositories/reminder_service.dart';
import '../models/backup_manifest.dart';
import 'backup_service.dart';
import 'backup_archive.dart';

/// Shares a finished backup file; picks a backup to restore.
typedef ShareBackupFile = Future<void> Function(String path);
typedef PickBackupFile = Future<String?> Function();

/// [BackupService] that writes a ZIP of the database and photo files.
class ZipBackupService implements BackupService {
  ZipBackupService({
    required this._database,
    required this._reminders,
    required this._documentsDirectory,
    required this._temporaryDirectory,
    required this._share,
    required this._pick,
    this._clock = systemClock,
  });

  final AppDatabase _database;
  final ReminderService _reminders;
  final Future<Directory> Function() _documentsDirectory;
  final Future<Directory> Function() _temporaryDirectory;
  final ShareBackupFile _share;
  final PickBackupFile _pick;
  final Clock _clock;

  static const String _logName = 'BackupService';
  static const String _lastBackupFile = 'last_backup.txt';
  static const String _notABackup = 'This file isn’t a Stashly backup.';
  static const String _newerBackup =
      'This backup is from a newer version of Stashly. Update the app first.';
  static const String _createFailed = 'Stashly could not create the backup.';
  static const String _restoreFailed =
      'Stashly could not restore the backup. Your data was not changed.';

  /// Photos live in `<documents>/stashly/items/<item id>/`.
  Future<String> _photosRoot() async =>
      p.join((await _documentsDirectory()).path, 'stashly');

  @override
  Future<BackupManifest> createAndShareBackup() async {
    final work = await _newWorkDir('export');
    try {
      final manifest = await _countContents();
      final databaseCopy = p.join(work.path, BackupArchive.databaseName);
      // Closing first writes everything to the main file, so the copy is a
      // complete, consistent snapshot. The next query reopens it.
      final databasePath = await _database.filePath();
      await _database.close();
      await File(databasePath).copy(databaseCopy);

      final stamp = manifest.createdAt.toIso8601String().substring(0, 10);
      final zipPath = p.join(work.path, 'stashly-backup-$stamp.zip');
      final photosRoot = await _photosRoot();
      final json = manifest.toJson();
      await Isolate.run(
        () => BackupArchive.write(
          zipPath: zipPath,
          databasePath: databaseCopy,
          photosRoot: photosRoot,
          manifest: json,
        ),
      );
      await File(databaseCopy).delete();

      await _share(zipPath);
      await _saveLastBackup(manifest.createdAt);
      return manifest;
    } on Failure {
      rethrow;
    } on Object catch (error, stackTrace) {
      developer.log(
        'Backup failed (${error.runtimeType})',
        name: _logName,
        stackTrace: stackTrace,
      );
      throw const StorageFailure(_createFailed);
    } finally {
      await _deleteQuietly(work);
    }
  }

  @override
  Future<DateTime?> lastBackupAt() async {
    try {
      final file = File(
        p.join((await _documentsDirectory()).path, _lastBackupFile),
      );
      if (!await file.exists()) return null;
      final millis = int.tryParse((await file.readAsString()).trim());
      return millis == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
    } on Object {
      return null;
    }
  }

  @override
  Future<String?> pickBackupFile() => _pick();

  @override
  Future<PreparedRestore> prepareRestore(String path) async {
    final staging = await _newWorkDir('restore');
    try {
      final manifest = await Isolate.run(
        () => BackupArchive.extract(
          zipPath: path,
          targetDir: staging.path,
          maxSchemaVersion: AppDatabase.schemaVersion,
        ),
      );
      await _checkDatabase(
        p.join(staging.path, BackupArchive.databaseName),
        manifest,
      );
      return PreparedRestore(manifest: manifest, stagingPath: staging.path);
    } on BackupRejected catch (rejected) {
      developer.log('Backup rejected: ${rejected.reason}', name: _logName);
      await _deleteQuietly(staging);
      throw ValidationFailure(
        rejected.newerSchema ? _newerBackup : _notABackup,
      );
    } on Object catch (error) {
      developer.log('Backup unreadable (${error.runtimeType})', name: _logName);
      await _deleteQuietly(staging);
      throw const ValidationFailure(_notABackup);
    }
  }

  @override
  Future<void> restore(PreparedRestore prepared) async {
    final staging = Directory(prepared.stagingPath);
    final databasePath = await _database.filePath();
    final itemsPath = p.join(await _photosRoot(), 'items');
    final rollback = await _newWorkDir('rollback');
    final moved = <(String from, String to)>[];

    Future<void> move(String from, String to) async {
      await _move(from, to);
      moved.add((from, to));
    }

    try {
      await _database.close();
      // 1. Set the current data aside so it can be put back.
      for (final suffix in ['', '-wal', '-shm', '-journal']) {
        final file = '$databasePath$suffix';
        if (await File(file).exists()) {
          await move(file, p.join(rollback.path, 'db$suffix'));
        }
      }
      if (await Directory(itemsPath).exists()) {
        await move(itemsPath, p.join(rollback.path, 'items'));
      }
      // 2. Put the backup in place and open it (older backups migrate).
      await move(
        p.join(staging.path, BackupArchive.databaseName),
        databasePath,
      );
      final stagedItems = p.join(staging.path, 'items');
      if (await Directory(stagedItems).exists()) {
        await Directory(p.dirname(itemsPath)).create(recursive: true);
        await move(stagedItems, itemsPath);
      }
      final db = await _database.database;
      await db.rawQuery('SELECT COUNT(*) FROM items');
    } on Object catch (error, stackTrace) {
      developer.log(
        'Restore failed, putting the previous data back '
        '(${error.runtimeType})',
        name: _logName,
        stackTrace: stackTrace,
      );
      await _database.close();
      for (final (from, to) in moved.reversed) {
        try {
          await _move(to, from);
        } on Object {
          developer.log('Could not undo one restore step', name: _logName);
        }
      }
      await _deleteQuietly(staging);
      await _deleteQuietly(rollback);
      throw const StorageFailure(_restoreFailed);
    }

    await _deleteQuietly(rollback);
    await _deleteQuietly(staging);
    await _reminders.rescheduleAll();
  }

  @override
  Future<void> discard(PreparedRestore prepared) =>
      _deleteQuietly(Directory(prepared.stagingPath));

  Future<BackupManifest> _countContents() async {
    final db = await _database.database;
    Future<int> count(String sql) async =>
        Sqflite.firstIntValue(await db.rawQuery(sql)) ?? 0;
    return BackupManifest(
      schemaVersion: AppDatabase.schemaVersion,
      createdAt: _clock(),
      itemCount: await count(
        'SELECT COUNT(*) FROM items WHERE deleted_at IS NULL',
      ),
      photoCount: await count('SELECT COUNT(*) FROM item_photos'),
    );
  }

  /// The unpacked database must be intact and match its manifest.
  Future<void> _checkDatabase(String path, BackupManifest manifest) {
    return _database.inspectFile(path, (db) async {
      final integrity = await db.rawQuery('PRAGMA integrity_check');
      if (integrity.first.values.first != 'ok') {
        throw const BackupRejected('database damaged');
      }
      final version = await db.getVersion();
      if (version != manifest.schemaVersion) {
        throw const BackupRejected('version mismatch');
      }
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name IN ('items', 'locations')",
      );
      if (tables.length != 2) throw const BackupRejected('missing tables');
    });
  }

  Future<void> _saveLastBackup(DateTime at) async {
    try {
      final file = File(
        p.join((await _documentsDirectory()).path, _lastBackupFile),
      );
      await file.writeAsString('${at.millisecondsSinceEpoch}');
    } on FileSystemException {
      developer.log('Could not record the backup time', name: _logName);
    }
  }

  Future<Directory> _newWorkDir(String purpose) async {
    final base = await _temporaryDirectory();
    return Directory(
      p.join(base.path, 'stashly-$purpose-${_clock().microsecondsSinceEpoch}'),
    ).create(recursive: true);
  }

  /// Renames when possible; copies across file systems otherwise.
  static Future<void> _move(String from, String to) async {
    final type = await FileSystemEntity.type(from);
    try {
      if (type == FileSystemEntityType.directory) {
        await Directory(from).rename(to);
      } else {
        await File(from).rename(to);
      }
    } on FileSystemException {
      if (type == FileSystemEntityType.directory) {
        await _copyDirectory(Directory(from), Directory(to));
        await Directory(from).delete(recursive: true);
      } else {
        await File(from).copy(to);
        await File(from).delete();
      }
    }
  }

  static Future<void> _copyDirectory(Directory from, Directory to) async {
    await to.create(recursive: true);
    await for (final entry in from.list()) {
      final target = p.join(to.path, p.basename(entry.path));
      if (entry is Directory) {
        await _copyDirectory(entry, Directory(target));
      } else if (entry is File) {
        await entry.copy(target);
      }
    }
  }

  static Future<void> _deleteQuietly(Directory dir) async {
    try {
      if (await dir.exists()) await dir.delete(recursive: true);
    } on FileSystemException {
      developer.log('Left a temporary folder behind', name: 'BackupService');
    }
  }
}
