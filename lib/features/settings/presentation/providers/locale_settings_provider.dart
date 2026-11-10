import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../domain/locale_preference.dart';
import '../../domain/locale_settings_repository.dart';

/// Holds the saved language choice and maps it to a [Locale] override.
class LocaleSettingsProvider extends ChangeNotifier {
  LocaleSettingsProvider(this._repository);

  final LocaleSettingsRepository _repository;

  LocalePreference _preference = LocalePreference.system;
  bool _isDisposed = false;

  LocalePreference get preference => _preference;

  /// Null follows the device language (falling back to English).
  Locale? get locale => _preference.locale;

  Future<void> load() async {
    _preference = await _repository.load();
    _notify();
  }

  Future<void> setPreference(LocalePreference preference) async {
    if (preference == _preference) return;
    _preference = preference;
    _notify();
    await _repository.save(preference);
  }

  /// Language currently in use, including when following the system.
  LocalePreference activeLanguage([List<Locale>? deviceLocales]) {
    final override = _preference.locale;
    if (override != null) return _preference;
    final resolved = basicLocaleListResolution(
      deviceLocales ?? WidgetsBinding.instance.platformDispatcher.locales,
      AppLocalizations.supportedLocales,
    );
    return LocalePreference.parse(resolved.languageCode);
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
