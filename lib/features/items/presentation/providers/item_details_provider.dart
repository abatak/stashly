import 'package:flutter/foundation.dart';

import '../../../../core/errors/failures.dart';
import '../../../locations/data/models/location.dart';
import '../../../locations/data/repositories/location_repository.dart';
import '../../../reminders/data/repositories/reminder_service.dart';
import '../../data/models/item.dart';
import '../../data/repositories/item_repository.dart';
import '../../../../core/utils/load_status.dart';

/// One item together with the full path of the location it is stored in.
/// Its photos are handled by `ItemGalleryProvider`.
class ItemDetailsProvider extends ChangeNotifier {
  ItemDetailsProvider(
    this._itemRepository,
    this._locationRepository,
    this._reminderService, {
    required this.itemId,
  });

  final ItemRepository _itemRepository;
  final LocationRepository _locationRepository;
  final ReminderService _reminderService;
  final String itemId;

  LoadStatus _status = LoadStatus.loading;
  String? _errorMessage;
  Item? _item;
  List<Location> _locationPath = const [];
  bool _isBusy = false;
  bool _isDisposed = false;

  LoadStatus get status => _status;
  String? get errorMessage => _errorMessage;
  Item? get item => _item;

  /// From the root location down to the item's location.
  List<Location> get locationPath => _locationPath;

  bool get isBusy => _isBusy;

  /// Shows the loading state only when nothing has been loaded yet.
  Future<void> load() async {
    if (_status != LoadStatus.ready) {
      _status = LoadStatus.loading;
      _errorMessage = null;
      _notify();
    }

    try {
      final item = await _itemRepository.getItemById(itemId);
      if (item == null) {
        throw const NotFoundFailure('This item no longer exists.');
      }
      _locationPath = await _locationRepository.getLocationPath(
        item.locationId,
      );
      _item = item;
      _status = LoadStatus.ready;
    } on Failure catch (failure) {
      _status = LoadStatus.error;
      _errorMessage = failure.message;
    }
    _notify();
  }

  /// [path] runs from the root down to the new location.
  /// Returns null on success, otherwise a message to show to the user.
  Future<String?> moveTo(List<Location> path) => _run(() async {
    _item = await _itemRepository.moveItem(itemId, locationId: path.last.id);
    _locationPath = path;
  });

  /// Moves the item to the trash and silences its reminders until it is
  /// restored. Returns null on success, otherwise a message to show.
  Future<String?> delete() => _run(() async {
    await _itemRepository.trashItem(itemId);
    await _reminderService.cancelNotificationsForItem(itemId);
  });

  Future<String?> _run(Future<void> Function() action) async {
    if (_isBusy) return 'Please wait until the current change is saved.';

    _isBusy = true;
    _notify();
    try {
      await action();
      return null;
    } on Failure catch (failure) {
      return failure.message;
    } finally {
      _isBusy = false;
      _notify();
    }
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
