import 'package:flutter/foundation.dart';

import '../../domain/onboarding_repository.dart';

/// Loads and updates whether the first-launch tour has been finished.
class OnboardingProvider extends ChangeNotifier {
  OnboardingProvider(this._repository);

  final OnboardingRepository _repository;

  bool _isReady = false;
  bool _isCompleted = false;
  bool _isDisposed = false;

  bool get isReady => _isReady;

  bool get isCompleted => _isCompleted;

  Future<void> load() async {
    _isCompleted = await _repository.isCompleted();
    _isReady = true;
    _notify();
  }

  Future<void> complete() async {
    if (_isCompleted) return;
    _isCompleted = true;
    _notify();
    await _repository.complete();
  }

  /// Development helper so the tour can be shown again. Not used in production UI.
  Future<void> resetOnboarding() async {
    await _repository.resetOnboarding();
    _isCompleted = false;
    _isReady = true;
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
