import 'package:flutter/foundation.dart';

import '../../../../core/errors/failures.dart';
import '../../../items/data/models/item.dart';
import '../../../items/data/repositories/item_repository.dart';
import '../../../locations/data/repositories/location_repository.dart';
import '../../../tags/data/models/tag_usage.dart';
import '../../../tags/data/repositories/tag_repository.dart';
import '../../data/repositories/recent_search_repository.dart';
import 'search_provider.dart';

/// What the Search tab shows before anything is typed: recent searches,
/// popular tags, items that need attention, and the counts on the filters.
class SearchDiscoverProvider extends ChangeNotifier {
  SearchDiscoverProvider(
    this._recent,
    this._items,
    this._locations,
    this._tags,
  );

  /// Lent and missing items shown under "Needs attention".
  static const int attentionLimit = 6;

  final RecentSearchRepository _recent;
  final ItemRepository _items;
  final LocationRepository _locations;
  final TagRepository _tags;

  List<String> _recentSearches = const [];
  List<TagUsage> _tagUsage = const [];
  List<ItemSearchResult> _attention = const [];
  int _lentCount = 0;
  int _missingCount = 0;
  bool _isDisposed = false;

  List<String> get recentSearches => _recentSearches;
  List<TagUsage> get tagUsage => _tagUsage;

  /// Lent items first, then missing ones, each with where it was kept.
  List<ItemSearchResult> get attention => _attention;
  int get lentCount => _lentCount;
  int get missingCount => _missingCount;

  Future<void> load() async {
    _recentSearches = await _recent.load();
    _notify();
    try {
      final tags = await _tags.getTagUsage();
      final lent = await _items.searchItems('', status: ItemStatus.lent);
      final missing = await _items.searchItems('', status: ItemStatus.missing);
      final attentionItems = [...lent, ...missing].take(attentionLimit);
      final paths = await _locations.getLocationPaths({
        for (final item in attentionItems) item.locationId,
      });
      _tagUsage = tags;
      _lentCount = lent.length;
      _missingCount = missing.length;
      _attention = [
        for (final item in attentionItems)
          ItemSearchResult(
            item: item,
            locationPath: paths[item.locationId] ?? const [],
          ),
      ];
    } on Failure {
      // The discover content is a convenience; search itself still works.
      _tagUsage = const [];
      _attention = const [];
    }
    _notify();
  }

  /// Remembers [query] as the newest recent search.
  Future<void> remember(String query) {
    final updated = RecentSearches.add(_recentSearches, query);
    if (listEquals(updated, _recentSearches)) return Future.value();
    _recentSearches = updated;
    _notify();
    return _recent.save(updated);
  }

  Future<void> forget(String query) {
    _recentSearches = [
      for (final search in _recentSearches)
        if (search != query) search,
    ];
    _notify();
    return _recent.save(_recentSearches);
  }

  Future<void> clearRecent() {
    _recentSearches = const [];
    _notify();
    return _recent.save(const []);
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
