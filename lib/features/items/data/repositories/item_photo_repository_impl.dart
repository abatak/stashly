import 'dart:developer' as developer;
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../../../core/database/database_errors.dart';
import '../../../../core/database/record_metadata.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/item_photo.dart';
import '../../domain/repositories/item_photo_repository.dart';
import '../datasources/item_gallery_local_data_source.dart';
import '../datasources/item_photo_local_data_source.dart';

class ItemPhotoRepositoryImpl implements ItemPhotoRepository {
  ItemPhotoRepositoryImpl(
    this._gallery,
    this._files, {
    this._clock = systemClock,
    this._generateId = generateRecordId,
  });

  final ItemGalleryLocalDataSource _gallery;
  final ItemPhotoLocalDataSource _files;
  final Clock _clock;
  final IdGenerator _generateId;

  static const String _logName = 'ItemPhotoRepository';
  static const _notFound = NotFoundFailure('This item no longer exists.');
  static const String _saveFailed = 'Stashly could not save the photo.';

  @override
  Future<List<ItemPhoto>> getItemPhotos(String itemId) => guardDatabaseCall(
    () => _gallery.findForItem(itemId),
    logName: _logName,
    failureMessage: 'Stashly could not load the photo.',
  );

  @override
  Future<ItemPhoto> addItemPhoto(
    String itemId, {
    required String sourcePath,
  }) async {
    final count = await guardDatabaseCall(
      () => _gallery.count(itemId),
      logName: _logName,
      failureMessage: _saveFailed,
    );
    if (count >= maxPhotosPerItem) {
      throw const ValidationFailure('This item already has 8 photos.');
    }

    // The file is copied first; if the database step fails it is removed
    // again so no unused file is left behind.
    final path = await _guardFiles(() => _files.save(itemId, sourcePath));
    final photo = ItemPhoto(
      id: _generateId(),
      itemId: itemId,
      path: path,
      position: count,
      createdAt: _clock(),
    );
    try {
      await guardDatabaseCall(
        () async {
          if (!await _gallery.append(photo)) throw _notFound;
        },
        logName: _logName,
        failureMessage: _saveFailed,
        mapError: (error) => error.isForeignKeyViolation ? _notFound : null,
      );
    } on Failure {
      await _deleteFileQuietly(path);
      rethrow;
    }
    return photo;
  }

  @override
  Future<void> removeItemPhoto(String itemId, String photoId) async {
    final removed = await guardDatabaseCall(
      () => _gallery.remove(itemId, photoId: photoId, now: _clock()),
      logName: _logName,
      failureMessage: _saveFailed,
    );
    if (removed == null) throw _notFound;
    await _deleteFileQuietly(removed);
  }

  @override
  Future<void> setCoverPhoto(String itemId, String photoId) =>
      guardDatabaseCall(
        () async {
          if (!await _gallery.makeCover(itemId, photoId, now: _clock())) {
            throw _notFound;
          }
        },
        logName: _logName,
        failureMessage: _saveFailed,
      );

  @override
  Future<Map<String, String>> findPhotoFiles(Set<String> references) async {
    final files = <String, String>{};
    for (final reference in references) {
      try {
        final file = await _files.resolve(reference);
        if (file != null) files[reference] = file;
      } on FileSystemException {
        // A thumbnail that can't be found just falls back to the icon.
      }
    }
    return files;
  }

  Future<String> _guardFiles(Future<String> Function() body) async {
    try {
      return await body();
    } on InvalidPhotoException {
      throw const ValidationFailure(
        'This photo can’t be used. Choose a different one.',
      );
    } on FileSystemException catch (error) {
      developer.log(
        'Photo file operation failed (OS error ${error.osError?.errorCode})',
        name: _logName,
      );
      throw const StorageFailure(_saveFailed);
    } on MissingPlatformDirectoryException {
      developer.log('Photo storage directory is unavailable', name: _logName);
      throw const StorageFailure(_saveFailed);
    }
  }

  /// The photo is already gone from the item, so a leftover file is only
  /// logged rather than undoing the change.
  Future<void> _deleteFileQuietly(String reference) async {
    try {
      await _files.delete(reference);
    } on FileSystemException {
      developer.log('Left an unused photo file behind', name: _logName);
    }
  }
}
