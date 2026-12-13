import '../models/backup_manifest.dart';

/// A validated backup, unpacked and ready to replace the current data.
class PreparedRestore {
  const PreparedRestore({required this.manifest, required this.stagingPath});

  final BackupManifest manifest;

  /// Where the backup was unpacked; deleted after restoring or discarding.
  final String stagingPath;
}

/// Saving everything (database and photos) to one file, and restoring it.
///
/// Methods throw a failure (validation for unusable files, storage for
/// file problems) when they cannot finish. A failed restore leaves the
/// current data as it was.
abstract interface class BackupService {
  /// Writes a backup and opens the share sheet so the user can save it
  /// somewhere safe, such as Files or a cloud drive.
  Future<BackupManifest> createAndShareBackup();

  /// When the last backup was made on this device, if ever.
  Future<DateTime?> lastBackupAt();

  /// Lets the user pick a backup file. Null when cancelled.
  Future<String?> pickBackupFile();

  /// Checks [path] thoroughly and unpacks it, without touching current data.
  Future<PreparedRestore> prepareRestore(String path);

  /// Replaces the current data with [prepared], then reschedules reminders.
  Future<void> restore(PreparedRestore prepared);

  /// Deletes the unpacked files of a restore the user cancelled.
  Future<void> discard(PreparedRestore prepared);
}
