import 'package:stashly/core/errors/failures.dart';
import 'package:stashly/features/backup/data/models/backup_manifest.dart';
import 'package:stashly/features/backup/data/datasources/backup_service.dart';

/// Records backup calls without touching files; widget tests can't do real
/// file I/O or isolates.
class FakeBackupService implements BackupService {
  DateTime? lastBackup;
  int created = 0;
  int restored = 0;
  int discarded = 0;

  /// What the next pick returns: a path, or null for a cancel.
  String? nextPick = '/backups/stashly-backup.zip';

  /// When set, preparing a restore fails with this.
  Failure? prepareFailure;

  static final manifest = BackupManifest(
    schemaVersion: 6,
    createdAt: DateTime.utc(2026, 11, 1),
    itemCount: 12,
    photoCount: 3,
  );

  @override
  Future<BackupManifest> createAndShareBackup() async {
    created++;
    lastBackup = DateTime.utc(2026, 11, 10);
    return manifest;
  }

  @override
  Future<DateTime?> lastBackupAt() async => lastBackup;

  @override
  Future<String?> pickBackupFile() async => nextPick;

  @override
  Future<PreparedRestore> prepareRestore(String path) async {
    final failure = prepareFailure;
    if (failure != null) throw failure;
    return PreparedRestore(manifest: manifest, stagingPath: '/staging');
  }

  @override
  Future<void> restore(PreparedRestore prepared) async => restored++;

  @override
  Future<void> discard(PreparedRestore prepared) async => discarded++;
}
