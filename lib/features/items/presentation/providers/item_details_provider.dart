import 'package:flutter/foundation.dart';

import '../../../../core/error/failures.dart';
import '../../../locations/domain/entities/location.dart';
import '../../../locations/domain/repositories/location_repository.dart';
import '../../../reminders/domain/services/reminder_service.dart';
import '../../domain/entities/item.dart';
import '../../domain/repositories/item_repository.dart';

enum ItemDetailsStatus { loading, ready, error }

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

  ItemDetailsStatus _status = ItemDetailsStatus.loading;
  String? _errorMessage;
  Item? _item;
  List<Location> _locationPath = const [];
  bool _isBusy = false;
  bool _isDisposed = false;

  ItemDetailsStatus get status => _status;
  String? get errorMessage => _errorMessage;
  Item? get item => _item;

  /// From the root location down to the item's location.
  List<Location> get locationPath => _locationPath;

  bool get isBusy => _isBusy;

  /// Shows the loading state only when nothing has been loaded yet.
  Future<void> load() async {
    if (_status != ItemDetailsStatus.ready) {
      _status = ItemDetailsStatus.loading;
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
      _status = ItemDetailsStatus.ready;
    } on Failure catch (failure) {
      _status = ItemDetailsStatus.error;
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
