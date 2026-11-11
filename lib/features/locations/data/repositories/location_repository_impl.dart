import 'package:sqflite/sqflite.dart';

import '../../../../core/database/database_errors.dart';
import '../../../../core/database/record_metadata.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/location.dart';
import '../../domain/entities/location_contents.dart';
import '../../domain/repositories/location_repository.dart';
import '../../domain/entities/location_summary.dart';
import '../datasources/location_local_data_source.dart';

class LocationRepositoryImpl implements LocationRepository {
  LocationRepositoryImpl(
    this._dataSource, {
    this._clock = systemClock,
    this._generateId = generateRecordId,
  });

  final LocationLocalDataSource _dataSource;
  final Clock _clock;
  final IdGenerator _generateId;

  static const String _logName = 'LocationRepository';
  static const _notFound = NotFoundFailure('This location no longer exists.');

  @override
  Future<Location> createLocation({
    required String name,
    String? parentId,
  }) async {
    final now = _clock();
    final location = Location(
      id: _generateId(),
      name: _validatedName(name),
      parentId: parentId,
      createdAt: now,
      updatedAt: now,
    );
    return guardDatabaseCall(
      () async {
        await _dataSource.insert(location);
        return location;
      },
      logName: _logName,
      failureMessage: 'Stashly could not save the location.',
      mapError: _mapWriteError,
    );
  }

  @override
  Future<Location?> getLocationById(String id) => guardDatabaseCall(
    () => _dataSource.findById(id),
    logName: _logName,
    failureMessage: 'Stashly could not load the location.',
  );

  @override
  Future<List<Location>> getChildLocations(String? parentId) =>
      guardDatabaseCall(
        () => _dataSource.findChildren(parentId),
        logName: _logName,
        failureMessage: 'Stashly could not load the locations.',
      );

  @override
  Future<List<LocationSummary>> getChildSummaries(String? parentId) =>
      guardDatabaseCall(
        () => _dataSource.findChildSummaries(parentId),
        logName: _logName,
        failureMessage: 'Stashly could not load the locations.',
      );

  @override
  Future<List<Location>> getAllLocations() => guardDatabaseCall(
    _dataSource.findAll,
    logName: _logName,
    failureMessage: 'Stashly could not load the locations.',
  );

  @override
  Future<int> countLocations() => guardDatabaseCall(
    _dataSource.count,
    logName: _logName,
    failureMessage: 'Stashly could not load the locations.',
  );

  @override
  Future<List<Location>> getLocationPath(String id) => guardDatabaseCall(
    () => _dataSource.findPath(id),
    logName: _logName,
    failureMessage: 'Stashly could not load the location.',
  );

  @override
  Future<Map<String, List<Location>>> getLocationPaths(Set<String> ids) =>
      guardDatabaseCall(
        () => _dataSource.findPaths(ids),
        logName: _logName,
        failureMessage: 'Stashly could not load the locations.',
      );

  @override
  Future<LocationContents> getLocationContents(String id) => guardDatabaseCall(
    () => _dataSource.countContents(id),
    logName: _logName,
    failureMessage: 'Stashly could not check what is in this location.',
  );

  @override
  Future<Location> updateLocation(
    String id, {
    required String name,
    required String? parentId,
  }) async {
    final validName = _validatedName(name);
    return guardDatabaseCall(
      () async {
        final existing = await _dataSource.findById(id);
        if (existing == null) throw _notFound;

        if (parentId != null &&
            await _dataSource.isSelfOrAncestor(
              locationId: id,
              candidateParentId: parentId,
            )) {
          throw const ValidationFailure(
            'A location cannot be moved inside itself.',
          );
        }

        final updated = Location(
          id: id,
          name: validName,
          parentId: parentId,
          createdAt: existing.createdAt,
          updatedAt: _clock(),
        );
        if (await _dataSource.update(updated) == 0) throw _notFound;
        return updated;
      },
      logName: _logName,
      failureMessage: 'Stashly could not save the location.',
      mapError: _mapWriteError,
    );
  }

  @override
  Future<void> deleteLocation(String id) async {
    final deletedRows = await guardDatabaseCall(
      () => _dataSource.delete(id),
      logName: _logName,
      failureMessage: 'Stashly could not delete the location.',
      mapError: (error) => error.isForeignKeyViolation
          ? const ValidationFailure(
              'Move or delete everything inside this location first.',
            )
          : null,
    );
    if (deletedRows == 0) throw _notFound;
  }

  String _validatedName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationFailure('Enter a name for the location.');
    }
    return trimmed;
  }

  Failure? _mapWriteError(DatabaseException error) {
    if (error.isUniqueConstraintError()) {
      return const ValidationFailure(
        'A location with this name already exists here.',
      );
    }
    if (error.isForeignKeyViolation) {
      return const ValidationFailure(
        'The selected parent location no longer exists.',
      );
    }
    return null;
  }
}
