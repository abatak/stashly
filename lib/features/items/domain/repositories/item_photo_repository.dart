import '../entities/item_photo.dart';

/// Most photos one item can have.
const int maxPhotosPerItem = 8;

/// An item's photos. The first is the cover shown in lists.
///
/// Methods throw a failure (validation, not found, storage or database)
/// when the change cannot be made.
abstract interface class ItemPhotoRepository {
  /// Cover first.
  Future<List<ItemPhoto>> getItemPhotos(String itemId);

  /// Keeps a copy of the image at [sourcePath] after the existing photos.
  /// Fails with a validation failure once [maxPhotosPerItem] is reached.
  Future<ItemPhoto> addItemPhoto(String itemId, {required String sourcePath});

  Future<void> removeItemPhoto(String itemId, String photoId);

  Future<void> setCoverPhoto(String itemId, String photoId);

  /// Device files for several photo references at once. References whose
  /// file is missing are left out.
  Future<Map<String, String>> findPhotoFiles(Set<String> references);
}
