import 'package:sqflite/sqflite.dart';

import '../../../../core/database/database_errors.dart';
import '../../../../core/database/record_metadata.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/reminder.dart';
import '../../domain/repositories/reminder_repository.dart';
import '../datasources/reminder_local_data_source.dart';

class ReminderRepositoryImpl implements ReminderRepository {
  ReminderRepositoryImpl(this._dataSource, {this._clock = systemClock});

  final ReminderLocalDataSource _dataSource;
  final Clock _clock;

  static const String _logName = 'ReminderRepository';
  static const _notFound = NotFoundFailure('This reminder no longer exists.');

  @override
  Future<Reminder> createReminder({
    required String itemId,
    required DateTime scheduledAt,
    String? message,
  }) {
    final createdAt = _clock();
    final storedAt = _stored(scheduledAt);
    final storedMessage = _normalizedMessage(message);
    return guardDatabaseCall(
      () async {
        final id = await _dataSource.insert(
          itemId: itemId,
          scheduledAt: storedAt,
          message: storedMessage,
          createdAt: createdAt,
        );
        return Reminder(
          id: id,
          itemId: itemId,
          scheduledAt: storedAt,
          message: storedMessage,
          createdAt: createdAt,
        );
      },
      logName: _logName,
      failureMessage: 'Stashly could not save the reminder.',
      mapError: _mapWriteError,
    );
  }

  @override
  Future<Reminder?> getReminderById(int id) => guardDatabaseCall(
    () => _dataSource.findById(id),
    logName: _logName,
    failureMessage: 'Stashly could not load the reminder.',
  );

  @override
  Future<List<Reminder>> getRemindersForItem(String itemId) =>
      guardDatabaseCall(
        () => _dataSource.findByItem(itemId),
        logName: _logName,
        failureMessage: 'Stashly could not load the reminder.',
      );

  @override
  Future<List<Reminder>> getUpcomingReminders() => guardDatabaseCall(
    () => _dataSource.findScheduledAfter(_clock()),
    logName: _logName,
    failureMessage: 'Stashly could not load your reminders.',
  );

  @override
  Future<int> countUpcomingReminders() => guardDatabaseCall(
    () => _dataSource.countScheduledAfter(_clock()),
    logName: _logName,
    failureMessage: 'Stashly could not load your reminders.',
  );

  @override
  Future<Reminder> updateReminder(
    int id, {
    required DateTime scheduledAt,
    required String? message,
  }) {
    final storedAt = _stored(scheduledAt);
    final storedMessage = _normalizedMessage(message);
    return guardDatabaseCall(
      () async {
        final existing = await _dataSource.findById(id);
        if (existing == null) throw _notFound;
        final updatedRows = await _dataSource.update(
          id,
          scheduledAt: storedAt,
          message: storedMessage,
        );
        if (updatedRows == 0) throw _notFound;
        return Reminder(
          id: id,
          itemId: existing.itemId,
          scheduledAt: storedAt,
          message: storedMessage,
          createdAt: existing.createdAt,
        );
      },
      logName: _logName,
      failureMessage: 'Stashly could not save the reminder.',
    );
  }

  @override
  Future<void> deleteReminder(int id) async {
    final deletedRows = await guardDatabaseCall(
      () => _dataSource.delete(id),
      logName: _logName,
      failureMessage: 'Stashly could not remove the reminder.',
    );
    if (deletedRows == 0) throw _notFound;
  }

  /// Stored in UTC with millisecond precision, like every other timestamp.
  DateTime _stored(DateTime time) => DateTime.fromMillisecondsSinceEpoch(
    time.millisecondsSinceEpoch,
    isUtc: true,
  );

  String? _normalizedMessage(String? message) {
    final trimmed = message?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  Failure? _mapWriteError(DatabaseException error) {
    if (error.isForeignKeyViolation) {
      return const NotFoundFailure('This item no longer exists.');
    }
    return null;
  }
}
