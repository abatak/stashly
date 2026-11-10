import 'package:flutter/foundation.dart';

import '../../../../core/error/failures.dart';
import '../../domain/repositories/app_startup_repository.dart';

enum AppStartupStatus { idle, loading, ready, error }

/// Exposes whether the local-first foundation is ready to be used.
class AppStartupProvider extends ChangeNotifier {
  AppStartupProvider(this._repository);

  final AppStartupRepository _repository;

  AppStartupStatus _status = AppStartupStatus.idle;
  String? _errorMessage;
  bool _isDisposed = false;

  AppStartupStatus get status => _status;
  String? get errorMessage => _errorMessage;

  Future<void> initialize() async {
    if (_status == AppStartupStatus.loading) return;

    _status = AppStartupStatus.loading;
    _errorMessage = null;
    _notify();

    try {
      await _repository.initializeLocalStorage();
      _status = AppStartupStatus.ready;
    } on Failure catch (failure) {
      _status = AppStartupStatus.error;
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
