import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;

import '../domain/backup_manifest.dart';

/// Why a file was rejected as a backup.
class BackupRejected implements Exception {
  const BackupRejected(this.reason, {this.newerSchema = false});

  /// For logs only; the user sees a plain message.
  final String reason;

  /// The backup is from a newer version of Stashly.
  final bool newerSchema;

  @override
  String toString() => 'BackupRejected: $reason';
}

/// The backup file format: a ZIP with `manifest.json`, `stashly.db` and the
/// photos under `photos/items/<item id>/<file>`.
///
/// Both functions only take and return plain values, so they can run in a
/// background isolate. Everything read from a backup is untrusted: entries
/// are checked against an allow list before anything is written.
abstract final class BackupArchive {
  static const String manifestName = 'manifest.json';
  static const String databaseName = 'stashly.db';
  static const String photosFolder = 'photos';

  /// Protects against "zip bombs" and runaway files.
  static const int maxEntries = 20000;
  static const int maxTotalBytes = 2 * 1024 * 1024 * 1024;
  static const int maxManifestBytes = 64 * 1024;

  static final RegExp _photoEntry = RegExp(
    r'^photos/items/[A-Za-z0-9-]{1,64}/[A-Za-z0-9_.-]{1,128}\.(jpe?g|png|heic|heif|webp)$',
    caseSensitive: false,
  );
  static final RegExp _photoFolder = RegExp(
    r'^photos/(items/([A-Za-z0-9-]{1,64}/)?)?$',
  );

  /// Writes [databasePath] and every photo under [photosRoot]/items into a
  /// new ZIP at [zipPath].
  static Future<void> write({
    required String zipPath,
    required String databasePath,
    required String photosRoot,
    required Map<String, Object> manifest,
  }) async {
    final encoder = ZipFileEncoder()..create(zipPath);
    try {
      encoder.addArchiveFile(
        ArchiveFile.string(manifestName, jsonEncode(manifest)),
      );
      await encoder.addFile(File(databasePath), databaseName);
      final items = Directory(p.join(photosRoot, 'items'));
      if (await items.exists()) {
        await for (final entry in items.list(recursive: true)) {
          if (entry is! File) continue;
          final relative = p.relative(entry.path, from: photosRoot);
          final name = p.posix.joinAll([photosFolder, ...p.split(relative)]);
          if (_photoEntry.hasMatch(name)) await encoder.addFile(entry, name);
        }
      }
    } finally {
      await encoder.close();
    }
  }

  /// Checks the ZIP at [zipPath] and unpacks it into [targetDir]
  /// (`stashly.db` and `items/...`). Throws [BackupRejected] before writing
  /// anything if the file is not a valid backup.
  static Future<BackupManifest> extract({
    required String zipPath,
    required String targetDir,
    required int maxSchemaVersion,
  }) async {
    final input = InputFileStream(zipPath);
    try {
      final Archive archive;
      try {
        archive = ZipDecoder().decodeStream(input);
      } on Object {
        throw const BackupRejected('not a zip file');
      }
      final manifest = _validate(archive, maxSchemaVersion);

      for (final file in archive) {
        if (!file.isFile) continue;
        final String target;
        if (file.name == databaseName) {
          target = p.join(targetDir, databaseName);
        } else if (file.name.startsWith('$photosFolder/')) {
          final parts = file.name.split('/').skip(1);
          target = p.joinAll([targetDir, ...parts]);
        } else {
          continue; // The manifest is already read.
        }
        // Belt and braces: never write outside the target folder.
        if (!p.isWithin(targetDir, target)) {
          throw const BackupRejected('entry outside target');
        }
        await Directory(p.dirname(target)).create(recursive: true);
        final output = OutputFileStream(target);
        try {
          file.writeContent(output);
        } finally {
          await output.close();
        }
      }
      return manifest;
    } finally {
      await input.close();
    }
  }

  static BackupManifest _validate(Archive archive, int maxSchemaVersion) {
    if (archive.length > maxEntries) {
      throw const BackupRejected('too many entries');
    }
    final names = <String>{};
    var total = 0;
    ArchiveFile? manifestFile;
    var hasDatabase = false;
    for (final file in archive) {
      final name = file.name;
      if (!names.add(name)) throw BackupRejected('duplicate entry $name');
      if (!file.isFile) {
        if (!_photoFolder.hasMatch(name)) {
          throw BackupRejected('unexpected folder $name');
        }
        continue;
      }
      total += file.size;
      if (total > maxTotalBytes) throw const BackupRejected('too large');
      if (name == manifestName) {
        if (file.size > maxManifestBytes) {
          throw const BackupRejected('manifest too large');
        }
        manifestFile = file;
      } else if (name == databaseName) {
        hasDatabase = true;
      } else if (!_photoEntry.hasMatch(name)) {
        throw BackupRejected('unexpected entry $name');
      }
    }
    if (manifestFile == null || !hasDatabase) {
      throw const BackupRejected('missing manifest or database');
    }

    final BackupManifest? manifest;
    try {
      manifest = BackupManifest.tryParse(
        jsonDecode(utf8.decode(manifestFile.readBytes()!)),
      );
    } on Object {
      throw const BackupRejected('unreadable manifest');
    }
    if (manifest == null) throw const BackupRejected('invalid manifest');
    if (manifest.schemaVersion > maxSchemaVersion) {
      throw const BackupRejected('newer schema', newerSchema: true);
    }
    return manifest;
  }
}
