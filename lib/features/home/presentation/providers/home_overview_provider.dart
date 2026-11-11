
import 'package:flutter/foundation.dart';

import '../../../../core/async/parallel.dart';
import '../../../../core/error/failures.dart';
import '../../../items/domain/entities/item.dart';
import '../../../items/domain/repositories/item_photo_repository.dart';
import '../../../items/domain/repositories/item_repository.dart';
import '../../../items/presentation/cover_photo_files.dart';
import '../../../items/domain/repositories/item_status_repository.dart';
import '../../../locations/domain/entities/location.dart';
import '../../../locations/domain/repositories/location_repository.dart';
import '../../../reminders/domain/repositories/reminder_repository.dart';
import '../../../tags/domain/entities/tag.dart';
import '../../../tags/domain/repositories/tag_repository.dart';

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

enum HomeOverviewStatus { loading, ready, error }

/// Counts and recently added items for the home screen.
class HomeOverviewProvider extends ChangeNotifier {
  HomeOverviewProvider(
    this._items,
    this._locations,
    this._reminders,
    this._tags, {
    ItemStatusRepository? status,
    this._photos,
  }) : _itemStatus = status;

  static const int recentLimit = 5;

  final ItemRepository _items;
  final LocationRepository _locations;
  final ReminderRepository _reminders;
  final TagRepository _tags;
  final ItemStatusRepository? _itemStatus;
  final ItemPhotoRepository? _photos;

  HomeOverviewStatus _status = HomeOverviewStatus.loading;
  String? _errorMessage;
  int _itemCount = 0;
  int _locationCount = 0;
  int _reminderCount = 0;
  int _lentCount = 0;
  int _missingCount = 0;
  List<RecentItem> _recentItems = const [];
  bool _isDisposed = false;

  HomeOverviewStatus get status => _status;
  String? get errorMessage => _errorMessage;
  int get itemCount => _itemCount;
  int get locationCount => _locationCount;
  int get reminderCount => _reminderCount;

  /// Items currently lent out.
  int get lentCount => _lentCount;

  /// Items marked as missing.
  int get missingCount => _missingCount;
  List<RecentItem> get recentItems => _recentItems;

  Future<void> load() async {
    if (_status != HomeOverviewStatus.ready) {
      _status = HomeOverviewStatus.loading;
      _errorMessage = null;
      _notify();
    }

    try {
      // Independent reads run together rather than one after another.
      final (
        (itemCount, locationCount, reminderCount),
        (lentCount, missingCount, recent),
      ) = await parallel2(
        parallel3(
          _items.countItems(),
          _locations.countLocations(),
          _reminders.countUpcomingReminders(),
        ),
        parallel3(
          _itemStatus?.countLentItems() ?? Future.value(0),
          _itemStatus?.countMissingItems() ?? Future.value(0),
          _items.getRecentItems(limit: recentLimit),
        ),
      );
      final (paths, tags, photoFiles) = await parallel3(
        _locations.getLocationPaths({
          for (final item in recent) item.locationId,
        }),
        _tags.getTagsForItems({for (final item in recent) item.id}),
        loadCoverPhotoFiles(_photos, recent),
      );
      _itemCount = itemCount;
      _locationCount = locationCount;
      _reminderCount = reminderCount;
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
      _status = HomeOverviewStatus.ready;
    } on Failure catch (failure) {
      _status = HomeOverviewStatus.error;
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
