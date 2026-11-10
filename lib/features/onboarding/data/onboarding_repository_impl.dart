import 'dart:developer' as developer;
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/onboarding_repository.dart';

/// Persists onboarding completion as a small file in the app documents folder.
class OnboardingRepositoryImpl implements OnboardingRepository {
  OnboardingRepositoryImpl({
    this.documentsDirectory = getApplicationDocumentsDirectory,
  });

  final Future<Directory> Function() documentsDirectory;

  static const String _logName = 'Onboarding';
  static const String _fileName = 'onboarding_completed.txt';

  @override
  Future<bool> isCompleted() async {
    try {
      final file = await _file();
      if (!await file.exists()) return false;
      return (await file.readAsString()).trim() == 'true';
    } on Object catch (error) {
      developer.log(
        'Could not load onboarding state (${error.runtimeType})',
        name: _logName,
      );
      return false;
    }
  }

  @override
  Future<void> complete() async {
    try {
      final file = await _file();
      await file.parent.create(recursive: true);
      await file.writeAsString('true');
    } on Object catch (error) {
      developer.log(
        'Could not save onboarding state (${error.runtimeType})',
        name: _logName,
      );
    }
  }

  @override
  Future<void> resetOnboarding() async {
    try {
      final file = await _file();
      if (await file.exists()) {
        await file.delete();
      }
    } on Object catch (error) {
      developer.log(
        'Could not reset onboarding state (${error.runtimeType})',
        name: _logName,
      );
    }
  }

  Future<File> _file() async {
    final documents = await documentsDirectory();
    return File(p.join(documents.path, 'stashly', _fileName));
  }
}
