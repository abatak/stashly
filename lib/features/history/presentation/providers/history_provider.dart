import 'package:flutter/foundation.dart';

import '../../../../core/errors/failures.dart';
import '../../../items/data/models/item_activity.dart';
import '../../../items/data/repositories/item_status_repository.dart';
import '../../../../core/utils/load_status.dart';

/// What happened to any item lately, for the app-wide history screen.
class HistoryProvider extends ChangeNotifier {
  HistoryProvider(this._repository);

  final ItemStatusRepository _repository;

  LoadStatus _status = LoadStatus.loading;
  String? _errorMessage;
  List<ItemActivity> _entries = const [];
  bool _isDisposed = false;

  LoadStatus get status => _status;
  String? get errorMessage => _errorMessage;

  /// Newest first.
  List<ItemActivity> get entries => _entries;

  /// Shows the loading state only when nothing has been loaded yet.
  Future<void> load() async {
    if (_status != LoadStatus.ready) {
      _status = LoadStatus.loading;
      _errorMessage = null;
      _notify();
    }
    try {
      _entries = await _repository.getRecentActivity();
      _status = LoadStatus.ready;
    } on Failure catch (failure) {
      _status = LoadStatus.error;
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
