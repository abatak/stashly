import 'package:flutter/material.dart';

import '../../data/models/locale_preference.dart';
import '../../data/repositories/locale_settings_repository.dart';

/// Holds the saved language choice and maps it to a [Locale] override.
class LocaleSettingsProvider extends ChangeNotifier {
  LocaleSettingsProvider(this._repository);

  final LocaleSettingsRepository _repository;

  LocalePreference _preference = LocalePreference.fallback;
  bool _isDisposed = false;
  bool _isLoaded = false;

  /// The saved choice has been read (or the default kept).
  bool get isLoaded => _isLoaded;

  LocalePreference get preference => _preference;

  /// Always set, so the app never follows the device language on its own.
  Locale get locale => _preference.locale;

  Future<void> load() async {
    _preference = await _repository.load();
    _isLoaded = true;
    _notify();
  }

  Future<void> setPreference(LocalePreference preference) async {
    if (preference == _preference) return;
    _preference = preference;
    _notify();
    await _repository.save(preference);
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
