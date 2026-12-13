import '../models/theme_preference.dart';

/// Stores the user's appearance choice. Independent of the database.
abstract interface class ThemeSettingsRepository {
  Future<ThemePreference> load();

  Future<void> save(ThemePreference preference);
}
