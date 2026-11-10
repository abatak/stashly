import 'dart:developer' as developer;

import 'package:sqflite/sqflite.dart';

import '../error/failures.dart';

extension DatabaseExceptionChecks on DatabaseException {
  bool get isForeignKeyViolation =>
      toString().contains('FOREIGN KEY constraint failed');
}

/// Runs [body] and converts sqflite errors into user-facing [Failure]s.
///
/// [mapError] can translate expected constraint violations into specific
/// failures; anything else becomes a [DatabaseFailure] with [failureMessage].
/// Only the SQLite result code is logged because exception messages can
/// contain SQL arguments with user data.
Future<T> guardDatabaseCall<T>(
  Future<T> Function() body, {
  required String logName,
  required String failureMessage,
  Failure? Function(DatabaseException error)? mapError,
}) async {
  try {
    return await body();
  } on Failure {
    rethrow;
  } on DatabaseException catch (error, stackTrace) {
    final mapped = mapError?.call(error);
    if (mapped != null) throw mapped;

    developer.log(
      'Database operation failed (result code ${error.getResultCode()})',
      name: logName,
      stackTrace: stackTrace,
    );
    throw DatabaseFailure(failureMessage);
  } catch (error, stackTrace) {
    developer.log(
      'Unexpected storage error (${error.runtimeType})',
      name: logName,
      stackTrace: stackTrace,
    );
    throw DatabaseFailure(failureMessage);
  }
}
