import 'dart:developer' as developer;
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/locale_preference.dart';
import '../domain/locale_settings_repository.dart';

/// Persists [LocalePreference] as a small file in the app documents folder.
class LocaleSettingsRepositoryImpl implements LocaleSettingsRepository {
  LocaleSettingsRepositoryImpl({
    this.documentsDirectory = getApplicationDocumentsDirectory,
  });

  final Future<Directory> Function() documentsDirectory;

  static const String _logName = 'LocaleSettings';
  static const String _fileName = 'locale_preference.txt';

  @override
  Future<LocalePreference> load() async {
    try {
      final file = await _file();
      if (!await file.exists()) return LocalePreference.fallback;
      return LocalePreference.parse((await file.readAsString()).trim());
    } on Object catch (error) {
      developer.log(
        'Could not load locale preference (${error.runtimeType})',
        name: _logName,
      );
      return LocalePreference.fallback;
    }
  }

  @override
  Future<void> save(LocalePreference preference) async {
    try {
      final file = await _file();
      await file.parent.create(recursive: true);
      await file.writeAsString(preference.name);
    } on Object catch (error) {
      developer.log(
        'Could not save locale preference (${error.runtimeType})',
        name: _logName,
      );
    }
  }

  Future<File> _file() async {
    final documents = await documentsDirectory();
    return File(p.join(documents.path, 'stashly', _fileName));
  }
}
