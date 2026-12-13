import '../../../../core/utils/record_metadata.dart';
import '../../../../core/errors/database_errors.dart';
import '../../../../core/errors/failures.dart';
import '../datasources/move_local_data_source.dart';
import '../models/move.dart';
import 'move_repository.dart';

/// [MoveRepository] on [MoveLocalDataSource]: validates input, chooses ids
/// and timestamps, and turns database errors into [Failure]s.
class MoveRepositoryImpl implements MoveRepository {
  MoveRepositoryImpl(
    this._dataSource, {
    this._clock = systemClock,
    this._generateId = generateRecordId,
  });

  final MoveLocalDataSource _dataSource;
  final Clock _clock;
  final IdGenerator _generateId;

  static const String _logName = 'MoveRepository';
  static const String _loadFailed = 'Stashly could not load your moves.';
  static const String _saveFailed = 'Stashly could not save the move.';
  static const String _nameRequired = 'Enter a name for the move.';
  static const String _countInvalid = 'Choose between 1 and 100 boxes.';
  static const String _tooMany = 'A move can have up to 300 boxes.';
  static const String _nameTaken =
      'A location with this name already exists here.';
  static const NotFoundFailure _notFound = NotFoundFailure(
    'This location no longer exists.',
  );

  @override
  Future<List<Move>> getMoves() => _read(_dataSource.findMoves);

  @override
  Future<Move?> getMove(String moveId) =>
      _read(() => _dataSource.findMove(moveId));

  @override
  Future<String> createMove({
    required String name,
    required int boxCount,
    required BoxNamer boxName,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw const ValidationFailure(_nameRequired);
    _checkCount(boxCount);
    return _write(() async {
      final id = _generateId();
      await _dataSource.insertMove(
        id: id,
        name: trimmed,
        now: _now(),
        boxes: [
          for (var number = 1; number <= boxCount; number++)
            _newBox(number, boxName),
        ],
      );
      return id;
    });
  }

  @override
  Future<void> addBoxes(String moveId, int count, {required BoxNamer boxName}) {
    _checkCount(count);
    return _write(() async {
      final result = await _dataSource.addBoxes(
        moveId,
        count: count,
        maxTotal: MoveRepository.maxBoxes,
        now: _now(),
        newBox: (number) => _newBox(number, boxName),
      );
      switch (result) {
        case AddBoxesResult.added:
          return;
        case AddBoxesResult.moveMissing:
          throw _notFound;
        case AddBoxesResult.tooMany:
          throw const ValidationFailure(_tooMany);
      }
    });
  }

  @override
  Future<List<MoveBox>> getBoxes(String moveId) =>
      _read(() => _dataSource.findBoxes(moveId));

  @override
  Future<void> setUnpacked(String boxId, {required bool unpacked}) =>
      _write(() async {
        final now = _now();
        final changed = await _dataSource.setUnpackedAt(
          boxId,
          unpacked ? now : null,
          now: now,
        );
        if (changed == 0) throw _notFound;
      });

  @override
  Future<int> removeEmptyUnpackedBoxes(String moveId) =>
      _write(() => _dataSource.removeEmptyUnpackedBoxes(moveId));

  NewBox _newBox(int number, BoxNamer boxName) =>
      (id: _generateId(), number: number, name: boxName(number));

  int _now() => _clock().millisecondsSinceEpoch;

  void _checkCount(int count) {
    if (count < 1 || count > MoveRepository.maxBoxesPerAdd) {
      throw const ValidationFailure(_countInvalid);
    }
  }

  Future<T> _read<T>(Future<T> Function() body) =>
      guardDatabaseCall(body, logName: _logName, failureMessage: _loadFailed);

  Future<T> _write<T>(Future<T> Function() body) => guardDatabaseCall(
    body,
    logName: _logName,
    failureMessage: _saveFailed,
    mapError: (error) => error.isUniqueConstraintError()
        ? const ValidationFailure(_nameTaken)
        : null,
  );
}
