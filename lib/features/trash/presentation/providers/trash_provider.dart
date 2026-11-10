import 'package:flutter/foundation.dart';

import '../../../../core/database/record_metadata.dart';
import '../../../../core/error/failures.dart';
import '../../../items/domain/entities/item.dart';
import '../../../items/domain/repositories/item_repository.dart';
import '../../../locations/domain/location_path_format.dart';
import '../../../locations/domain/repositories/location_repository.dart';
import '../../../reminders/domain/services/reminder_service.dart';

enum TrashStatus { loading, ready, error }

/// A trashed item with what the list shows about it.
class TrashedItem {
  const TrashedItem({
    required this.item,
    required this.locationPath,
    required this.daysLeft,
  });

  final Item item;
  final String locationPath;

  /// Whole days until the item is deleted for good.
  final int daysLeft;
}

/// The trash: trashed items and restoring or deleting them.
class TrashProvider extends ChangeNotifier {
  TrashProvider(
    this._items,
    this._locations,
    this._reminders, {
    this._clock = systemClock,
  });

  final ItemRepository _items;
  final LocationRepository _locations;
  final ReminderService _reminders;
  final Clock _clock;

  TrashStatus _status = TrashStatus.loading;
  List<TrashedItem> _trashed = const [];
  String? _errorMessage;
  bool _isBusy = false;
  bool _disposed = false;

  TrashStatus get status => _status;
  List<TrashedItem> get trashed => _trashed;
  String? get errorMessage => _errorMessage;
  bool get isBusy => _isBusy;

  Future<void> load() async {
    try {
      final items = await _items.getTrashedItems();
      final paths = await _locations.getLocationPaths({
        for (final item in items) item.locationId,
      });
      final now = _clock();
      _trashed = [
        for (final item in items)
          TrashedItem(
            item: item,
            locationPath: formatLocationPath(paths[item.locationId] ?? []),
            daysLeft: _daysLeft(item.deletedAt!, now),
          ),
      ];
      _status = TrashStatus.ready;
      _errorMessage = null;
    } on Failure catch (failure) {
      _status = TrashStatus.error;
      _errorMessage = failure.message;
    }
    _notify();
  }

  /// Returns null on success, otherwise a message to show.
  Future<String?> restore(String itemId) => _run(() async {
    await _items.restoreItem(itemId);
    await _reminders.rescheduleForItem(itemId);
  });

  Future<String?> deleteForever(String itemId) =>
      _run(() => _items.deleteItemPermanently(itemId));

  Future<String?> emptyTrash() => _run(_items.emptyTrash);

  int _daysLeft(DateTime deletedAt, DateTime now) {
    // Rounded up, so a just-deleted item shows the full 30 days.
    final remaining = deletedAt.add(trashRetention).difference(now);
    if (remaining.isNegative) return 0;
    const minutesPerDay = Duration.minutesPerDay;
    return (remaining.inMinutes + minutesPerDay - 1) ~/ minutesPerDay;
  }

  Future<String?> _run(Future<void> Function() action) async {
    if (_isBusy) return null;
    _isBusy = true;
    _notify();
    try {
      await action();
      await load();
      return null;
    } on Failure catch (failure) {
      return failure.message;
    } finally {
      _isBusy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
