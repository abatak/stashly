import 'dart:developer' as developer;

import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/error/failures.dart';
import '../../domain/repositories/app_startup_repository.dart';

class AppStartupRepositoryImpl implements AppStartupRepository {
  AppStartupRepositoryImpl(this._database, {this._housekeeping});

  final AppDatabase _database;

  /// Cleanup run once storage is open, such as emptying expired trash.
  final Future<void> Function()? _housekeeping;

  @override
  Future<void> initializeLocalStorage() async {
    try {
      await _database.database;
      await _runHousekeeping();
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

  /// Cleanup must never stop the app from starting, so failures are only
  /// logged and retried on the next launch.
  Future<void> _runHousekeeping() async {
    try {
      await _housekeeping?.call();
    } on Failure catch (failure) {
      developer.log(
        'Startup cleanup skipped: ${failure.runtimeType}',
        name: 'AppStartupRepository',
      );
    }
  }
}
