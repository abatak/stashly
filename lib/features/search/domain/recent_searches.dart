/// Stores what the user searched for lately, newest first.
abstract interface class RecentSearchRepository {
  /// Never throws: a missing or unreadable store reads as empty.
  Future<List<String>> load();

  /// Never throws: a failed save is logged and the list stays in memory.
  Future<void> save(List<String> searches);
}

/// Rules for the recent-search list, shared by every store.
abstract final class RecentSearches {
  static const int maxCount = 8;

  /// Longer queries are not worth offering again.
  static const int maxLength = 80;

  /// [query] moved (or added) to the front, without case-insensitive
  /// duplicates, capped at [maxCount]. Blank or very long queries are not
  /// kept.
  static List<String> add(List<String> searches, String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty || trimmed.length > maxLength) return searches;
    final key = trimmed.toLowerCase();
    return [
      trimmed,
      ...searches.where((search) => search.toLowerCase() != key),
    ].take(maxCount).toList();
  }

  /// Keeps only entries that [add] would have kept, for stored data.
  static List<String> sanitize(Iterable<Object?> stored) {
    var searches = <String>[];
    for (final entry in stored.toList().reversed) {
      if (entry is String) searches = add(searches, entry);
    }
    return searches;
  }
}
