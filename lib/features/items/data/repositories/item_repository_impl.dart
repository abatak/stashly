import 'dart:developer' as developer;
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../core/database/database_errors.dart';
import '../../../../core/database/record_metadata.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/item.dart';
import '../../domain/repositories/item_repository.dart';
import '../../domain/entities/item_photo.dart';
import '../datasources/item_gallery_local_data_source.dart';
import '../datasources/item_local_data_source.dart';
import '../datasources/item_photo_local_data_source.dart';

class ItemRepositoryImpl implements ItemRepository {
  ItemRepositoryImpl(
    this._dataSource, {
    ItemPhotoLocalDataSource? photoDataSource,
    this._clock = systemClock,
    this._generateId = generateRecordId,
    ItemGalleryLocalDataSource? galleryDataSource,
  }) : _photos = photoDataSource ?? ItemPhotoLocalDataSource(),
       _gallery =
           galleryDataSource ??
           ItemGalleryLocalDataSource(_dataSource.appDatabase);

  final ItemLocalDataSource _dataSource;
  final ItemPhotoLocalDataSource _photos;
  final ItemGalleryLocalDataSource _gallery;
  final Clock _clock;
  final IdGenerator _generateId;

  static const String _logName = 'ItemRepository';

  /// Keeps result lists short enough to render and resolve paths for quickly.
  static const int searchResultLimit = 50;
  static const _notFound = NotFoundFailure('This item no longer exists.');
  static const String _savePhotoFailed = 'Stashly could not save the photo.';

  @override
  Future<Item> createItem({
    required String name,
    required String locationId,
    String? notes,
  }) async {
    final now = _clock();
    final item = Item(
      id: _generateId(),
      name: _validatedName(name),
      notes: _normalizedNotes(notes),
      locationId: locationId,
      photoPath: null,
      createdAt: now,
      updatedAt: now,
    );
    return guardDatabaseCall(
      () async {
        await _dataSource.insert(item);
        return item;
      },
      logName: _logName,
      failureMessage: 'Stashly could not save the item.',
      mapError: _mapWriteError,
    );
  }

  @override
  Future<Item?> getItemById(String id) => guardDatabaseCall(
    () => _dataSource.findById(id),
    logName: _logName,
    failureMessage: 'Stashly could not load the item.',
  );

  @override
  Future<List<Item>> getItemsByLocation(String locationId) => guardDatabaseCall(
    () => _dataSource.findByLocation(locationId),
    logName: _logName,
    failureMessage: 'Stashly could not load the items.',
  );

  @override
  Future<List<Item>> getAllItems() => guardDatabaseCall(
    _dataSource.findAll,
    logName: _logName,
    failureMessage: 'Stashly could not load the items.',
  );

  @override
  Future<int> countItems() => guardDatabaseCall(
    _dataSource.count,
    logName: _logName,
    failureMessage: 'Stashly could not load the items.',
  );

  @override
  Future<List<Item>> getRecentItems({int limit = 5}) => guardDatabaseCall(
    () => _dataSource.findRecent(limit: limit),
    logName: _logName,
    failureMessage: 'Stashly could not load the items.',
  );

  @override
  Future<List<Item>> searchItems(
    String query, {
    String? tagId,
    ItemStatus? status,
    bool hasPhoto = false,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty && tagId == null && status == null && !hasPhoto) {
      return const [];
    }
    return guardDatabaseCall(
      () => _dataSource.search(
        trimmed,
        limit: searchResultLimit,
        tagId: tagId,
        status: status,
        hasPhoto: hasPhoto,
      ),
      logName: _logName,
      failureMessage: 'Stashly could not search your items.',
    );
  }

  @override
  Future<Item> updateItem(
    String id, {
    required String name,
    required String locationId,
    required String? notes,
  }) async {
    final validName = _validatedName(name);
    return guardDatabaseCall(
      () async {
        final existing = await _dataSource.findById(id);
        if (existing == null) throw _notFound;

        final updated = Item(
          id: id,
          name: validName,
          notes: _normalizedNotes(notes),
          locationId: locationId,
          photoPath: existing.photoPath,
          createdAt: existing.createdAt,
          updatedAt: _clock(),
        );
        if (await _dataSource.update(updated) == 0) throw _notFound;
        return updated;
      },
      logName: _logName,
      failureMessage: 'Stashly could not save the item.',
      mapError: _mapWriteError,
    );
  }

  @override
  Future<Item> moveItem(String id, {required String locationId}) {
    return guardDatabaseCall(
      () async {
        final existing = await _dataSource.findById(id);
        if (existing == null) throw _notFound;

        final updatedAt = _clock();
        final updatedRows = await _dataSource.updateLocation(
          id,
          locationId: locationId,
          updatedAt: updatedAt,
        );
        if (updatedRows == 0) throw _notFound;

        return Item(
          id: id,
          name: existing.name,
          notes: existing.notes,
          locationId: locationId,
          photoPath: existing.photoPath,
          createdAt: existing.createdAt,
          updatedAt: updatedAt,
        );
      },
      logName: _logName,
      failureMessage: 'Stashly could not move the item.',
      mapError: _mapWriteError,
    );
  }

  @override
  Future<void> trashItem(String id) => guardDatabaseCall(
    () async {
      final now = _clock();
      final rows = await _dataSource.setTrashed(id, deletedAt: now, now: now);
      if (rows == 0) throw _notFound;
    },
    logName: _logName,
    failureMessage: 'Stashly could not delete the item.',
  );

  @override
  Future<Item> restoreItem(String id) => guardDatabaseCall(
    () async {
      final rows = await _dataSource.setTrashed(
        id,
        deletedAt: null,
        now: _clock(),
      );
      final restored = await _dataSource.findById(id);
      if (rows == 0 || restored == null) throw _notFound;
      return restored;
    },
    logName: _logName,
    failureMessage: 'Stashly could not restore the item.',
  );

  @override
  Future<List<Item>> getTrashedItems() => guardDatabaseCall(
    _dataSource.findTrashed,
    logName: _logName,
    failureMessage: 'Stashly could not load the trash.',
  );

  @override
  Future<void> deleteItemPermanently(String id) async {
    final existing = await guardDatabaseCall(
      () async {
        final existing = await _dataSource.findById(id);
        if (existing == null || await _dataSource.delete(id) == 0) {
          throw _notFound;
        }
        return existing;
      },
      logName: _logName,
      failureMessage: 'Stashly could not delete the item.',
    );
    // An item has photo files exactly when it has a cover photo.
    if (existing.photoPath != null) {
      await _cleanUpPhotoFiles(() => _photos.deleteAllForItem(id));
    }
  }

  @override
  Future<int> emptyTrash() async {
    final trashed = await getTrashedItems();
    for (final item in trashed) {
      await deleteItemPermanently(item.id);
    }
    return trashed.length;
  }

  @override
  Future<void> purgeExpiredTrash() async {
    final expired = await guardDatabaseCall(
      () => _dataSource.findTrashedIdsBefore(_clock().subtract(trashRetention)),
      logName: _logName,
      failureMessage: 'Stashly could not clean up the trash.',
    );
    for (final id in expired) {
      await deleteItemPermanently(id);
    }
    // Also catches photos of trashed items removed with their location.
    final remaining = await guardDatabaseCall(
      _dataSource.findAllIds,
      logName: _logName,
      failureMessage: 'Stashly could not clean up the trash.',
    );
    await _cleanUpPhotoFiles(() => _photos.deleteFoldersExcept(remaining));
  }

  @override
  Future<Item> setItemPhoto(String id, {required String sourcePath}) async {
    await _findExisting(id);

    // The new file is stored first so the item never points to a photo that
    // was not saved; the replaced file is removed only once the new
    // reference is in the database.
    final photoPath = await _guardPhotoFiles(
      () => _photos.save(id, sourcePath),
      failureMessage: _savePhotoFailed,
    );
    final String replaced;
    try {
      replaced = await guardDatabaseCall(
        () async {
          final replaced = await _gallery.replaceCover(
            ItemPhoto(
              id: _generateId(),
              itemId: id,
              path: photoPath,
              position: 0,
              createdAt: _clock(),
            ),
          );
          if (replaced == null) throw _notFound;
          return replaced;
        },
        logName: _logName,
        failureMessage: _savePhotoFailed,
      );
    } on Failure {
      await _cleanUpPhotoFiles(() => _photos.delete(photoPath));
      rethrow;
    }
    if (replaced.isNotEmpty) {
      await _cleanUpPhotoFiles(() => _photos.delete(replaced));
    }
    return _findExisting(id);
  }

  @override
  Future<Item> removeItemPhoto(String id) async {
    final existing = await _findExisting(id);
    if (existing.photoPath == null) return existing;

    final removed = await guardDatabaseCall(
      () => _gallery.remove(id, now: _clock()),
      logName: _logName,
      failureMessage: _savePhotoFailed,
    );
    if (removed == null) throw _notFound;
    await _cleanUpPhotoFiles(() => _photos.delete(removed));
    return _findExisting(id);
  }

  @override
  Future<String?> findPhotoFile(String photoPath) => _guardPhotoFiles(
    () => _photos.resolve(photoPath),
    failureMessage: 'Stashly could not load the photo.',
  );

  Future<Item> _findExisting(String id) async {
    final existing = await getItemById(id);
    if (existing == null) throw _notFound;
    return existing;
  }

  /// Converts file errors into a [StorageFailure] or, for unusable images,
  /// a [ValidationFailure]. Only the OS error code is logged because paths
  /// and messages can identify user content.
  Future<T> _guardPhotoFiles<T>(
    Future<T> Function() body, {
    required String failureMessage,
  }) async {
    try {
      return await body();
    } on InvalidPhotoException {
      throw const ValidationFailure(
        'This photo can’t be used. Choose a different one.',
      );
    } on FileSystemException catch (error, stackTrace) {
      developer.log(
        'Photo file operation failed (OS error ${error.osError?.errorCode})',
        name: _logName,
        stackTrace: stackTrace,
      );
      throw StorageFailure(failureMessage);
    } on MissingPlatformDirectoryException catch (_, stackTrace) {
      developer.log(
        'Photo storage directory is unavailable',
        name: _logName,
        stackTrace: stackTrace,
      );
      throw StorageFailure(failureMessage);
    }
  }

  /// Removing a file that is no longer referenced must not undo a change
  /// that has already been saved, so failures here are only logged.
  Future<void> _cleanUpPhotoFiles(Future<void> Function() body) async {
    try {
      await _guardPhotoFiles(body, failureMessage: 'Cleanup failed.');
    } on StorageFailure {
      developer.log('Left an unused photo file behind', name: _logName);
    }
  }

  String _validatedName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationFailure('Enter a name for the item.');
    }
    return trimmed;
  }

  String? _normalizedNotes(String? notes) {
    final trimmed = notes?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  Failure? _mapWriteError(DatabaseException error) {
    if (error.isForeignKeyViolation) {
      return const ValidationFailure('The selected location no longer exists.');
    }
    return null;
  }
}
