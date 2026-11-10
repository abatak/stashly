import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../../core/database/record_metadata.dart';

/// The picked file is missing, empty or not an image Stashly accepts.
class InvalidPhotoException implements Exception {
  const InvalidPhotoException();
}

/// Stores item photos as files in the app's documents directory:
/// `<documents>/stashly/items/<item-id>/<unique-name>.<ext>`.
///
/// Photos are identified by a reference relative to `<documents>/stashly`,
/// so they keep working when the platform moves the app's container (iOS
/// does this on updates). Throws [FileSystemException],
/// [InvalidPhotoException] or [MissingPlatformDirectoryException].
class ItemPhotoLocalDataSource {
  ItemPhotoLocalDataSource({
    this._baseDirectory = getApplicationDocumentsDirectory,
    this._generateId = generateRecordId,
  });

  final Future<Directory> Function() _baseDirectory;
  final IdGenerator _generateId;
  String? _rootPath;

  static const String _rootFolder = 'stashly';
  static const String _itemsFolder = 'items';
  static const Set<String> _imageExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.heic',
    '.heif',
    '.webp',
  };

  /// Copies the image at [sourcePath] into [itemId]'s folder under a new
  /// unique name and returns its reference. The source file is left as is.
  Future<String> save(String itemId, String sourcePath) async {
    final source = File(sourcePath);
    final extension = p.extension(sourcePath).toLowerCase();
    if (!_imageExtensions.contains(extension) ||
        !await source.exists() ||
        await source.length() == 0) {
      throw const InvalidPhotoException();
    }

    final reference = p.posix.join(
      _itemsFolder,
      itemId,
      '${_generateId()}$extension',
    );
    final target = File(await _absolutePath(reference));
    await target.parent.create(recursive: true);
    try {
      await source.copy(target.path);
    } on FileSystemException {
      if (await target.exists()) await target.delete();
      rethrow;
    }
    return reference;
  }

  /// The file for [reference], or null when it no longer exists.
  Future<String?> resolve(String reference) async {
    final path = await _absolutePath(reference);
    return await File(path).exists() ? path : null;
  }

  /// Deletes the file for [reference]; a file that is already gone is fine.
  Future<void> delete(String reference) async {
    final file = File(await _absolutePath(reference));
    if (await file.exists()) await file.delete();
  }

  /// Deletes every photo file stored for [itemId].
  Future<void> deleteAllForItem(String itemId) async {
    final folder = Directory(
      await _absolutePath(p.posix.join(_itemsFolder, itemId)),
    );
    if (await folder.exists()) await folder.delete(recursive: true);
  }

  /// Deletes photo folders of items that no longer exist, for example after
  /// their location was deleted together with its trashed items.
  Future<void> deleteFoldersExcept(Set<String> itemIds) async {
    final items = Directory(await _absolutePath(_itemsFolder));
    if (!await items.exists()) return;
    await for (final entry in items.list()) {
      if (entry is Directory && !itemIds.contains(p.basename(entry.path))) {
        await entry.delete(recursive: true);
      }
    }
  }

  Future<String> _absolutePath(String reference) async {
    final root = _rootPath ??= p.join(
      (await _baseDirectory()).path,
      _rootFolder,
    );
    final path = p.normalize(p.joinAll([root, ...p.posix.split(reference)]));
    if (!p.isWithin(root, path)) {
      throw FileSystemException('Photo reference outside photo storage');
    }
    return path;
  }
}
