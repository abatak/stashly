import 'dart:developer' as developer;
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/theme_preference.dart';
import '../domain/theme_settings_repository.dart';

/// Persists [ThemePreference] as a small file in the app documents folder.
class ThemeSettingsRepositoryImpl implements ThemeSettingsRepository {
  ThemeSettingsRepositoryImpl({
    this._documentsDirectory = getApplicationDocumentsDirectory,
  });

  final Future<Directory> Function() _documentsDirectory;

  static const String _logName = 'ThemeSettings';
  static const String _fileName = 'theme_preference.txt';

  @override
  Future<ThemePreference> load() async {
    try {
      final file = await _file();
      if (!await file.exists()) return ThemePreference.system;
      final value = (await file.readAsString()).trim();
      return ThemePreference.values.byName(value);
    } on Object catch (error) {
      developer.log(
        'Could not load theme preference (${error.runtimeType})',
        name: _logName,
      );
      return ThemePreference.system;
    }
  }

  @override
  Future<void> save(ThemePreference preference) async {
    try {
      final file = await _file();
      await file.parent.create(recursive: true);
      await file.writeAsString(preference.name);
    } on Object catch (error) {
      developer.log(
        'Could not save theme preference (${error.runtimeType})',
        name: _logName,
      );
    }
  }

  Future<File> _file() async {
    final documents = await _documentsDirectory();
    return File(p.join(documents.path, 'stashly', _fileName));
  }
}
