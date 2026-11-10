import 'package:flutter/foundation.dart';

import '../../../../core/error/failures.dart';
import '../../../locations/domain/entities/location.dart';
import '../../../locations/domain/repositories/location_repository.dart';
import '../../../reminders/domain/services/reminder_service.dart';
import '../../domain/entities/item.dart';
import '../../domain/repositories/item_repository.dart';
import '../../domain/services/photo_picker.dart';

enum ItemDetailsStatus { loading, ready, error }

/// One item together with the full path of the location it is stored in
/// and its photo.
class ItemDetailsProvider extends ChangeNotifier {
  ItemDetailsProvider(
    this._itemRepository,
    this._locationRepository,
    this._photoPicker,
    this._reminderService, {
    required this.itemId,
  });

  final ItemRepository _itemRepository;
  final LocationRepository _locationRepository;
  final PhotoPicker _photoPicker;
  final ReminderService _reminderService;
  final String itemId;

  ItemDetailsStatus _status = ItemDetailsStatus.loading;
  String? _errorMessage;
  Item? _item;
  List<Location> _locationPath = const [];
  String? _photoFile;
  bool _isBusy = false;
  bool _isPhotoBusy = false;
  bool _isDisposed = false;

  ItemDetailsStatus get status => _status;
  String? get errorMessage => _errorMessage;
  Item? get item => _item;

  /// From the root location down to the item's location.
  List<Location> get locationPath => _locationPath;

  /// The photo file to display, or null when there is none to show.
  String? get photoFile => _photoFile;

  /// The item refers to a photo whose file could not be found.
  bool get isPhotoMissing => _item?.photoPath != null && _photoFile == null;
  bool get isBusy => _isBusy;

  /// A photo is being picked, saved or removed.
  bool get isPhotoBusy => _isPhotoBusy;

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
      _photoFile = await _findPhotoFile(item);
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

  /// Deletes the item with its reminders and cancels their notifications.
  /// Returns null on success, otherwise a message to show to the user.
  Future<String?> delete() => _run(() async {
    await _itemRepository.deleteItem(itemId);
    await _reminderService.cancelNotificationsForItem(itemId);
  });

  /// Adds a photo, or replaces the current one, from [source].
  /// Returns null on success or when the user cancels, otherwise a message.
  Future<String?> pickPhoto(PhotoSource source) => _runPhotoChange(() async {
    final pickedFile = await _photoPicker.pickPhoto(source);
    if (pickedFile == null) return;

    final item = await _itemRepository.setItemPhoto(
      itemId,
      sourcePath: pickedFile,
    );
    _photoFile = await _findPhotoFile(item);
    _item = item;
  });

  /// Returns null on success, otherwise a message to show to the user.
  Future<String?> removePhoto() => _runPhotoChange(() async {
    _item = await _itemRepository.removeItemPhoto(itemId);
    _photoFile = null;
  });

  /// A photo that cannot be located is shown as missing rather than
  /// failing the whole screen, so the user can still replace or remove it.
  Future<String?> _findPhotoFile(Item item) async {
    final photoPath = item.photoPath;
    if (photoPath == null) return null;
    try {
      return await _itemRepository.findPhotoFile(photoPath);
    } on StorageFailure {
      return null;
    }
  }

  Future<String?> _runPhotoChange(Future<void> Function() action) async {
    if (_isBusy) return 'Please wait until the current change is saved.';

    _isPhotoBusy = true;
    try {
      return await _run(action);
    } finally {
      _isPhotoBusy = false;
      _notify();
    }
  }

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
