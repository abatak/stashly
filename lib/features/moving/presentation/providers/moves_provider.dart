import 'package:flutter/foundation.dart';

import '../../../../core/errors/failures.dart';
import '../../data/models/move.dart';
import '../../data/repositories/move_repository.dart';
import '../../../../core/utils/load_status.dart';

/// The list of moves in moving mode, and starting a new one.
class MovesProvider extends ChangeNotifier {
  MovesProvider(this._repository);

  final MoveRepository _repository;

  LoadStatus _status = LoadStatus.loading;
  List<Move> _moves = const [];
  String? _errorMessage;
  bool _disposed = false;

  LoadStatus get status => _status;
  List<Move> get moves => _moves;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    try {
      _moves = await _repository.getMoves();
      _status = LoadStatus.ready;
      _errorMessage = null;
    } on Failure catch (failure) {
      _status = LoadStatus.error;
      _errorMessage = failure.message;
    }
    _notify();
  }

  /// Returns the new move's id, or throws a [Failure] to show.
  Future<String> create({
    required String name,
    required int boxCount,
    required BoxNamer boxName,
  }) async {
    final id = await _repository.createMove(
      name: name,
      boxCount: boxCount,
      boxName: boxName,
    );
    await load();
    return id;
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
