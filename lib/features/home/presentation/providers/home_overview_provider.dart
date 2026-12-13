import 'package:flutter/foundation.dart';

import '../../../../core/errors/failures.dart';
import '../../../items/data/models/item.dart';
import '../../../items/data/repositories/item_photo_repository.dart';
import '../../../items/data/repositories/item_repository.dart';
import '../../../items/presentation/providers/cover_photo_files.dart';
import '../../../items/data/repositories/item_status_repository.dart';
import '../../../locations/data/models/location.dart';
import '../../../locations/data/models/location_summary.dart';
import '../../../locations/data/repositories/location_repository.dart';
import '../../../tags/data/models/tag.dart';
import '../../../tags/data/repositories/tag_repository.dart';
import '../../../../core/utils/load_status.dart';

class RecentItem {
  const RecentItem({
    required this.item,
    required this.locationPath,
    required this.tags,
    this.photoFile,
  });

  final Item item;
  final List<Location> locationPath;
  final List<Tag> tags;

  /// The cover photo file for the thumbnail, if there is one.
  final String? photoFile;
}

/// Counts, top-level places and recently added items for the home screen.
class HomeOverviewProvider extends ChangeNotifier {
  HomeOverviewProvider(
    this._items,
    this._locations,
    this._tags, {
    ItemStatusRepository? status,
    this._photos,
  }) : _itemStatus = status;

  static const int recentLimit = 5;

  final ItemRepository _items;
  final LocationRepository _locations;
  final TagRepository _tags;
  final ItemStatusRepository? _itemStatus;
  final ItemPhotoRepository? _photos;

  LoadStatus _status = LoadStatus.loading;
  String? _errorMessage;
  int _itemCount = 0;
  int _locationCount = 0;
  int _lentCount = 0;
  int _missingCount = 0;
  List<RecentItem> _recentItems = const [];
  List<LocationSummary> _spaces = const [];
  bool _isDisposed = false;

  LoadStatus get status => _status;
  String? get errorMessage => _errorMessage;
  int get itemCount => _itemCount;
  int get locationCount => _locationCount;

  /// Items currently lent out.
  int get lentCount => _lentCount;

  /// Items marked as missing.
  int get missingCount => _missingCount;
  List<RecentItem> get recentItems => _recentItems;

  /// Top-level places with how much each holds.
  List<LocationSummary> get spaces => _spaces;

  Future<void> load() async {
    if (_status != LoadStatus.ready) {
      _status = LoadStatus.loading;
      _errorMessage = null;
      _notify();
    }

    try {
      final itemCount = await _items.countItems();
      final locationCount = await _locations.countLocations();
      final spaces = await _locations.getChildSummaries(null);
      final lentCount = await _itemStatus?.countLentItems() ?? 0;
      final missingCount = await _itemStatus?.countMissingItems() ?? 0;
      final recent = await _items.getRecentItems(limit: recentLimit);
      final paths = await _locations.getLocationPaths({
        for (final item in recent) item.locationId,
      });
      final tags = await _tags.getTagsForItems({
        for (final item in recent) item.id,
      });
      final photoFiles = await loadCoverPhotoFiles(_photos, recent);
      _itemCount = itemCount;
      _locationCount = locationCount;
      _spaces = spaces;
      _lentCount = lentCount;
      _missingCount = missingCount;
      _recentItems = [
        for (final item in recent)
          RecentItem(
            item: item,
            locationPath: paths[item.locationId] ?? const [],
            tags: tags[item.id] ?? const [],
            photoFile: photoFiles[item.id],
          ),
      ];
      _status = LoadStatus.ready;
    } on Failure catch (failure) {
      _status = LoadStatus.error;
      _errorMessage = failure.message;
    }
    _notify();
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
