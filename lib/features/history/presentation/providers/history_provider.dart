import 'package:flutter/foundation.dart';

import '../../../../core/error/failures.dart';
import '../../../items/domain/entities/item_activity.dart';
import '../../../items/domain/repositories/item_status_repository.dart';

enum HistoryStatus { loading, ready, error }

/// What happened to any item lately, for the app-wide history screen.
class HistoryProvider extends ChangeNotifier {
  HistoryProvider(this._repository);

  final ItemStatusRepository _repository;

  HistoryStatus _status = HistoryStatus.loading;
  String? _errorMessage;
  List<ItemActivity> _entries = const [];
  bool _isDisposed = false;

  HistoryStatus get status => _status;
  String? get errorMessage => _errorMessage;

  /// Newest first.
  List<ItemActivity> get entries => _entries;

  /// Shows the loading state only when nothing has been loaded yet.
  Future<void> load() async {
    if (_status != HistoryStatus.ready) {
      _status = HistoryStatus.loading;
      _errorMessage = null;
      _notify();
    }
    try {
      _entries = await _repository.getRecentActivity();
      _status = HistoryStatus.ready;
    } on Failure catch (failure) {
      _status = HistoryStatus.error;
      _errorMessage = failure.message;
    }
    _notify();
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
