import 'package:stashly/core/error/failures.dart';
import 'package:stashly/features/items/domain/entities/item.dart';
import 'package:stashly/features/items/domain/repositories/item_repository.dart';
import 'package:stashly/features/locations/domain/entities/location.dart';
import 'package:stashly/features/locations/domain/entities/location_contents.dart';
import 'package:stashly/features/locations/domain/entities/location_summary.dart';
import 'package:stashly/features/locations/domain/repositories/location_repository.dart';
import 'package:stashly/features/reminders/domain/entities/reminder.dart';
import 'package:stashly/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:stashly/features/tags/domain/entities/tag.dart';
import 'package:stashly/features/tags/domain/entities/tag_usage.dart';
import 'package:stashly/features/tags/domain/repositories/tag_repository.dart';

const testFailure = DatabaseFailure('Boom.');

Future<T> _fail<T>() => Future.error(testFailure);

/// Every call fails with [testFailure], to exercise error states.
class FailingLocationRepository implements LocationRepository {
  @override
  Future<Location> createLocation({required String name, String? parentId}) =>
      _fail();

  @override
  Future<Location?> getLocationById(String id) => _fail();

  @override
  Future<List<Location>> getChildLocations(String? parentId) => _fail();

  @override
  Future<List<Location>> getAllLocations() => _fail();

  @override
  Future<List<LocationSummary>> getChildSummaries(String? parentId) => _fail();

  @override
  Future<int> countLocations() => _fail();

  @override
  Future<List<Location>> getLocationPath(String id) => _fail();

  @override
  Future<Map<String, List<Location>>> getLocationPaths(Set<String> ids) =>
      _fail();

  @override
  Future<LocationContents> getLocationContents(String id) => _fail();

  @override
  Future<Location> updateLocation(
    String id, {
    required String name,
    required String? parentId,
  }) => _fail();

  @override
  Future<void> deleteLocation(String id) => _fail();
}

/// Every call fails with [testFailure], to exercise error states.
class FailingItemRepository implements ItemRepository {
  @override
  Future<Item> createItem({
    required String name,
    required String locationId,
    String? notes,
  }) => _fail();

  @override
  Future<Item?> getItemById(String id) => _fail();

  @override
  Future<List<Item>> getItemsByLocation(String locationId) => _fail();

  @override
  Future<List<Item>> getAllItems() => _fail();

  @override
  Future<int> countItems() => _fail();

  @override
  Future<List<Item>> getRecentItems({int limit = 5}) => _fail();

  @override
  Future<List<Item>> searchItems(
    String query, {
    String? tagId,
    ItemStatus? status,
    bool hasPhoto = false,
  }) => _fail();

  @override
  Future<Item> setItemPhoto(String id, {required String sourcePath}) => _fail();

  @override
  Future<Item> removeItemPhoto(String id) => _fail();

  @override
  Future<String?> findPhotoFile(String photoPath) => _fail();

  @override
  Future<Item> updateItem(
    String id, {
    required String name,
    required String locationId,
    required String? notes,
  }) => _fail();

  @override
  Future<Item> moveItem(String id, {required String locationId}) => _fail();

  @override
  Future<void> trashItem(String id) => _fail();

  @override
  Future<Item> restoreItem(String id) => _fail();

  @override
  Future<List<Item>> getTrashedItems() => _fail();

  @override
  Future<void> deleteItemPermanently(String id) => _fail();

  @override
  Future<int> emptyTrash() => _fail();

  @override
  Future<void> purgeExpiredTrash() => _fail();
}

/// Every call fails with [testFailure], to exercise error states.
class FailingReminderRepository implements ReminderRepository {
  @override
  Future<Reminder> createReminder({
    required String itemId,
    required DateTime scheduledAt,
    String? message,
  }) => _fail();

  @override
  Future<Reminder?> getReminderById(int id) => _fail();

  @override
  Future<List<Reminder>> getRemindersForItem(String itemId) => _fail();

  @override
  Future<List<Reminder>> getUpcomingReminders() => _fail();

  @override
  Future<int> countUpcomingReminders() => _fail();

  @override
  Future<Reminder> updateReminder(
    int id, {
    required DateTime scheduledAt,
    required String? message,
  }) => _fail();

  @override
  Future<void> deleteReminder(int id) => _fail();
}

class FailingTagRepository implements TagRepository {
  @override
  Future<Tag> getOrCreateTag(String name) => _fail();

  @override
  Future<List<Tag>> getAllTags() => _fail();

  @override
  Future<List<TagUsage>> getTagUsage({int limit = 12}) => _fail();

  @override
  Future<List<Tag>> getTagsForItem(String itemId) => _fail();

  @override
  Future<Map<String, List<Tag>>> getTagsForItems(Set<String> itemIds) =>
      _fail();

  @override
  Future<List<Tag>> setItemTags(String itemId, Iterable<String> names) =>
      _fail();

  @override
  Future<Tag> addTagToItem(String itemId, String name) => _fail();

  @override
  Future<void> removeTagFromItem(String itemId, String tagId) => _fail();
}
