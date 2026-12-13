import '../models/locale_preference.dart';

/// Stores the user's language choice. Independent of the database.
abstract interface class LocaleSettingsRepository {
  Future<LocalePreference> load();

  Future<void> save(LocalePreference preference);
}
