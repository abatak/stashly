import 'package:flutter/material.dart';

import '../../data/models/theme_preference.dart';
import '../../data/repositories/theme_settings_repository.dart';

/// Holds the saved appearance choice and maps it to [ThemeMode].
class ThemeSettingsProvider extends ChangeNotifier {
  ThemeSettingsProvider(this._repository);

  final ThemeSettingsRepository _repository;

  ThemePreference _preference = ThemePreference.system;
  bool _isDisposed = false;
  bool _isLoaded = false;

  /// The saved choice has been read (or the default kept).
  bool get isLoaded => _isLoaded;

  ThemePreference get preference => _preference;

  ThemeMode get themeMode => switch (_preference) {
    ThemePreference.system => ThemeMode.system,
    ThemePreference.light => ThemeMode.light,
    ThemePreference.dark => ThemeMode.dark,
  };

  Future<void> load() async {
    _preference = await _repository.load();
    _isLoaded = true;
    _notify();
  }

  Future<void> setPreference(ThemePreference preference) async {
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
