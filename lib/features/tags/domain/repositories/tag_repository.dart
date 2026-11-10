import '../entities/tag.dart';

/// Persistence contract for tags and their item assignments.
abstract interface class TagRepository {
  /// Creates [name] if needed and returns the stored tag.
  Future<Tag> getOrCreateTag(String name);

  /// Every tag currently assigned to at least one item, by name.
  Future<List<Tag>> getAllTags();

  Future<List<Tag>> getTagsForItem(String itemId);

  /// Tags for several items at once, keyed by item id. Items with no tags
  /// are left out.
  Future<Map<String, List<Tag>>> getTagsForItems(Set<String> itemIds);

  /// Replaces the item's tags with [names]. Blank names are ignored.
  Future<List<Tag>> setItemTags(String itemId, Iterable<String> names);

  Future<Tag> addTagToItem(String itemId, String name);

  Future<void> removeTagFromItem(String itemId, String tagId);
}
