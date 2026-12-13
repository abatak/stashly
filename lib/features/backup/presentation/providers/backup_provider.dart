import 'package:flutter/foundation.dart';

import '../../../../core/errors/failures.dart';
import '../../data/datasources/backup_service.dart';

/// What the backup screen is busy with, for its progress text.
enum BackupWork { none, backingUp, checking, restoring }

/// Making a backup, and picking, checking and restoring one.
class BackupProvider extends ChangeNotifier {
  BackupProvider(this._service);

  final BackupService _service;

  BackupWork _work = BackupWork.none;
  DateTime? _lastBackupAt;
  bool _disposed = false;

  BackupWork get work => _work;
  bool get isWorking => _work != BackupWork.none;
  DateTime? get lastBackupAt => _lastBackupAt;

  Future<void> load() async {
    _lastBackupAt = await _service.lastBackupAt();
    _notify();
  }

  /// Returns null on success, otherwise a message to show.
  Future<String?> createBackup() => _run(BackupWork.backingUp, () async {
    await _service.createAndShareBackup();
    _lastBackupAt = await _service.lastBackupAt();
  });

  /// Lets the user pick a backup and checks it. Returns the prepared
  /// restore, or null with no error when the user cancelled.
  Future<({PreparedRestore? prepared, String? error})> pickAndPrepare() async {
    if (isWorking) return (prepared: null, error: null);
    final path = await _service.pickBackupFile();
    if (path == null) return (prepared: null, error: null);
    PreparedRestore? prepared;
    final error = await _run(BackupWork.checking, () async {
      prepared = await _service.prepareRestore(path);
    });
    return (prepared: prepared, error: error);
  }

  Future<String?> restore(PreparedRestore prepared) =>
      _run(BackupWork.restoring, () => _service.restore(prepared));

  Future<void> discard(PreparedRestore prepared) => _service.discard(prepared);

  Future<String?> _run(BackupWork work, Future<void> Function() action) async {
    if (isWorking) return null;
    _work = work;
    _notify();
    try {
      await action();
      return null;
    } on Failure catch (failure) {
      return failure.message;
    } finally {
      _work = BackupWork.none;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
