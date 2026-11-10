import '../entities/item.dart';

/// Persistence contract for items, independent of any storage technology.
///
/// Methods throw a failure (validation, not found or database) when the
/// operation cannot be completed.
abstract interface class ItemRepository {
  Future<Item> createItem({
    required String name,
    required String locationId,
    String? notes,
  });

  Future<Item?> getItemById(String id);

  /// Items stored directly in [locationId], not in its sub-locations.
  Future<List<Item>> getItemsByLocation(String locationId);

  Future<List<Item>> getAllItems();

  Future<int> countItems();

  /// Newest items first, capped at [limit].
  Future<List<Item>> getRecentItems({int limit = 5});

  /// Items whose name or tag contains [query], ignoring case and surrounding
  /// whitespace. When [tagId] is set, only items with that tag are returned.
  /// Returns an empty list for a blank query unless a tag filter is set.
  Future<List<Item>> searchItems(String query, {String? tagId});

  /// Replaces the editable fields; changing [locationId] moves the item.
  Future<Item> updateItem(
    String id, {
    required String name,
    required String locationId,
    required String? notes,
  });

  /// Changes only where the item is stored.
  Future<Item> moveItem(String id, {required String locationId});

  /// Deletes the item together with its photo.
  Future<void> deleteItem(String id);

  /// Keeps a copy of the image at [sourcePath] as the item's photo and
  /// replaces any previous photo. If this fails, the previous photo is kept.
  Future<Item> setItemPhoto(String id, {required String sourcePath});

  /// Removes the item's photo, if it has one. Also works when the photo
  /// file has already gone missing.
  Future<Item> removeItemPhoto(String id);

  /// The file for an item's [Item.photoPath] on this device, or null when
  /// the file no longer exists.
  Future<String?> findPhotoFile(String photoPath);
}
