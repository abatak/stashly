import 'dart:developer' as developer;

import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/error/failures.dart';
import '../../domain/repositories/app_startup_repository.dart';

class AppStartupRepositoryImpl implements AppStartupRepository {
  AppStartupRepositoryImpl(this._database);

  final AppDatabase _database;

  @override
  Future<void> initializeLocalStorage() async {
    try {
      await _database.database;
    } on DatabaseException catch (error, stackTrace) {
      developer.log(
        'Failed to open the local database',
        name: 'AppStartupRepository',
        error: error,
        stackTrace: stackTrace,
      );
      throw const DatabaseFailure();
    } catch (error, stackTrace) {
      developer.log(
        'Unexpected error while preparing local storage',
        name: 'AppStartupRepository',
        error: error,
        stackTrace: stackTrace,
      );
      throw const UnknownFailure('Stashly could not start up.');
    }
  }
}
