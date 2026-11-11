import '../entities/tag.dart';
import '../entities/tag_usage.dart';

/// Persistence contract for tags and their item assignments.
abstract interface class TagRepository {
  /// Creates [name] if needed and returns the stored tag.
  Future<Tag> getOrCreateTag(String name);

  /// Every tag currently assigned to at least one item, by name.
  Future<List<Tag>> getAllTags();

  /// The [limit] most used tags with their item counts.
  Future<List<TagUsage>> getTagUsage({int limit = 12});

  Future<List<Tag>> getTagsForItem(String itemId);

  /// Tags for several items at once, keyed by item id. Items with no tags
  /// are left out.
  Future<Map<String, List<Tag>>> getTagsForItems(Set<String> itemIds);

  /// Replaces the item's tags with [names]. Blank names are ignored.
  Future<List<Tag>> setItemTags(String itemId, Iterable<String> names);

  Future<Tag> addTagToItem(String itemId, String name);

  Future<void> removeTagFromItem(String itemId, String tagId);
}
