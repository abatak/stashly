import '../entities/item.dart';
import '../entities/item_activity.dart';
import '../entities/item_event.dart';

/// Lending, missing and found, and the history of what happened to an item.
///
/// Methods throw a failure (not found or database) when the change cannot
/// be made. Every change is recorded in the item's history.
abstract interface class ItemStatusRepository {
  /// Marks the item as lent to [to], optionally due back on [until].
  Future<Item> lendItem(String id, {required String to, DateTime? until});

  /// The lent item is back where it belongs.
  Future<Item> markReturned(String id);

  /// The item is not where Stashly says it is.
  Future<Item> markMissing(String id);

  /// The item turned up again, optionally somewhere new.
  Future<Item> markFound(String id, {String? movedToLocationId});

  /// Newest first; [limit] caps how many events are returned.
  Future<List<ItemEvent>> getHistory(String id, {int? limit});

  /// What happened to any item lately, newest first.
  Future<List<ItemActivity>> getRecentActivity({int limit = 200});

  Future<int> countLentItems();

  Future<int> countMissingItems();
}
