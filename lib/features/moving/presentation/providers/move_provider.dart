import 'package:flutter/foundation.dart';

import '../../../../core/errors/failures.dart';
import '../../data/models/move.dart';
import '../../data/repositories/move_repository.dart';

enum MoveStatus { loading, ready, gone, error }

/// One move: its boxes, ticking them off, adding boxes and tidying up.
class MoveProvider extends ChangeNotifier {
  MoveProvider(this._repository, {required this.moveId});

  final MoveRepository _repository;
  final String moveId;

  MoveStatus _status = MoveStatus.loading;
  Move? _move;
  List<MoveBox> _boxes = const [];
  String? _errorMessage;
  bool _isBusy = false;
  bool _disposed = false;

  /// Bumped by every load and every change shown ahead of the database, so
  /// a load that started before a newer change does not undo it.
  int _version = 0;

  MoveStatus get status => _status;
  Move? get move => _move;
  List<MoveBox> get boxes => _boxes;
  String? get errorMessage => _errorMessage;
  bool get isBusy => _isBusy;

  /// Unpacked boxes with nothing left in them, which tidying up removes.
  bool get hasEmptyUnpacked =>
      _boxes.any((box) => box.isUnpacked && box.isEmpty);

  Future<void> load() async {
    final version = ++_version;
    try {
      final move = await _repository.getMove(moveId);
      final boxes = move == null
          ? const <MoveBox>[]
          : await _repository.getBoxes(moveId);
      if (version != _version) return;
      if (move == null) {
        _status = MoveStatus.gone;
      } else {
        _move = move;
        _boxes = boxes;
        _status = MoveStatus.ready;
      }
      _errorMessage = null;
    } on Failure catch (failure) {
      if (version != _version) return;
      _status = MoveStatus.error;
      _errorMessage = failure.message;
    }
    _notify();
  }

  /// Returns null on success, otherwise a message to show.
  Future<String?> setUnpacked(MoveBox box, {required bool unpacked}) async {
    // Shown at once; the list reloads from the database afterwards.
    _version++;
    _boxes = [
      for (final b in _boxes)
        if (b.id == box.id)
          MoveBox(
            id: b.id,
            number: b.number,
            name: b.name,
            itemCount: b.itemCount,
            hasPlaces: b.hasPlaces,
            unpackedAt: unpacked ? DateTime.now().toUtc() : null,
          )
        else
          b,
    ];
    _notify();
    // Not behind the busy guard: ticking several boxes quickly must work.
    try {
      await _repository.setUnpacked(box.id, unpacked: unpacked);
      return null;
    } on Failure catch (failure) {
      return failure.message;
    } finally {
      await load();
    }
  }

  Future<String?> addBoxes(int count, {required BoxNamer boxName}) =>
      _run(() => _repository.addBoxes(moveId, count, boxName: boxName));

  /// Returns how many boxes were removed, or a message to show.
  Future<({int removed, String? error})> removeEmptyUnpacked() async {
    var removed = 0;
    final error = await _run(() async {
      removed = await _repository.removeEmptyUnpackedBoxes(moveId);
    });
    return (removed: removed, error: error);
  }

  Future<String?> _run(Future<void> Function() action) async {
    if (_isBusy) return null;
    _isBusy = true;
    _notify();
    try {
      await action();
      return null;
    } on Failure catch (failure) {
      return failure.message;
    } finally {
      _isBusy = false;
      await load();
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
