import 'package:flutter/foundation.dart';

import '../../../../core/error/failures.dart';
import '../../../locations/domain/entities/location.dart';
import '../../../locations/domain/repositories/location_repository.dart';
import '../../domain/entities/item.dart';
import '../../domain/repositories/item_repository.dart';

enum ItemFormStatus { loading, ready, error }

/// Backs the add and edit item screens. Editing when [itemId] is set.
class ItemFormProvider extends ChangeNotifier {
  ItemFormProvider(
    this._itemRepository,
    this._locationRepository, {
    this.itemId,
    this.initialLocationId,
  });

  final ItemRepository _itemRepository;
  final LocationRepository _locationRepository;
  final String? itemId;
  final String? initialLocationId;

  ItemFormStatus _status = ItemFormStatus.loading;
  String? _errorMessage;
  Item? _existingItem;
  List<Location> _locationPath = const [];
  bool _isSaving = false;
  bool _isDisposed = false;

  bool get isEditing => itemId != null;
  ItemFormStatus get status => _status;
  String? get errorMessage => _errorMessage;
  Item? get existingItem => _existingItem;
  bool get isSaving => _isSaving;

  /// From the root down to the selected location; empty when none is chosen.
  List<Location> get locationPath => _locationPath;
  Location? get selectedLocation =>
      _locationPath.isEmpty ? null : _locationPath.last;

  Future<void> load() async {
    _status = ItemFormStatus.loading;
    _errorMessage = null;
    _notify();

    try {
      final id = itemId;
      var locationId = initialLocationId;
      if (id != null) {
        final item = await _itemRepository.getItemById(id);
        if (item == null) {
          throw const NotFoundFailure('This item no longer exists.');
        }
        _existingItem = item;
        locationId = item.locationId;
      }
      _locationPath = locationId == null
          ? const []
          : await _locationRepository.getLocationPath(locationId);
      _status = ItemFormStatus.ready;
    } on Failure catch (failure) {
      _status = ItemFormStatus.error;
      _errorMessage = failure.message;
    }
    _notify();
  }

  /// [path] runs from the root down to the chosen location.
  void selectLocation(List<Location> path) {
    _locationPath = path;
    _notify();
  }

  /// Returns null on success, otherwise a message to show to the user.
  Future<String?> save({required String name, required String notes}) async {
    if (_isSaving) return 'Please wait until the item is saved.';
    final location = selectedLocation;
    if (location == null) return 'Choose where this item is stored.';

    _isSaving = true;
    _notify();
    try {
      final id = itemId;
      if (id == null) {
        await _itemRepository.createItem(
          name: name,
          locationId: location.id,
          notes: notes,
        );
      } else {
        await _itemRepository.updateItem(
          id,
          name: name,
          locationId: location.id,
          notes: notes,
        );
      }
      return null;
    } on Failure catch (failure) {
      return failure.message;
    } finally {
      _isSaving = false;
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
