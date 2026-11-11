import '../entities/item.dart';

/// Persistence contract for items, independent of any storage technology.
///
/// Methods throw a failure (validation, not found or database) when the
/// operation cannot be completed.
/// How long a trashed item can still be restored.
const Duration trashRetention = Duration(days: 30);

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
  /// When [status] is set, only items with that status are returned, and
  /// [hasPhoto] keeps only items with a photo; a blank query with any
  /// filter lists every match.
  Future<List<Item>> searchItems(
    String query, {
    String? tagId,
    ItemStatus? status,
    bool hasPhoto = false,
  });

  /// Replaces the editable fields; changing [locationId] moves the item.
  Future<Item> updateItem(
    String id, {
    required String name,
    required String locationId,
    required String? notes,
  });

  /// Changes only where the item is stored.
  Future<Item> moveItem(String id, {required String locationId});

  /// Moves the item to the trash. It disappears from lists, counts and
  /// search, but can be restored for [trashRetention].
  Future<void> trashItem(String id);

  /// Brings a trashed item back to where it was.
  Future<Item> restoreItem(String id);

  /// Trashed items, most recently trashed first.
  Future<List<Item>> getTrashedItems();

  /// Deletes a trashed item for good, together with its photos.
  Future<void> deleteItemPermanently(String id);

  /// Deletes every trashed item for good. Returns how many were deleted.
  Future<int> emptyTrash();

  /// Deletes items that have been in the trash longer than
  /// [trashRetention], and photo files no item uses any more.
  Future<void> purgeExpiredTrash();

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
