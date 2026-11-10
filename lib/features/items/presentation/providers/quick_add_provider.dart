import 'package:flutter/foundation.dart';

import '../../../../core/error/failures.dart';
import '../../../locations/domain/entities/location.dart';
import '../../../locations/domain/repositories/location_repository.dart';
import '../../../reminders/domain/services/reminder_service.dart';
import '../../../tags/domain/repositories/tag_repository.dart';
import '../../domain/repositories/item_repository.dart';
import '../../domain/services/photo_picker.dart';

enum QuickAddStatus { loading, ready, error }

/// Creates an item and optionally its tags, photo and reminder in one step.
class QuickAddProvider extends ChangeNotifier {
  QuickAddProvider(
    this._items,
    this._locations,
    this._tags,
    this._photoPicker,
    this._reminders, {
    this.initialLocationId,
  });

  final ItemRepository _items;
  final LocationRepository _locations;
  final TagRepository _tags;
  final PhotoPicker _photoPicker;
  final ReminderService _reminders;
  final String? initialLocationId;

  QuickAddStatus _status = QuickAddStatus.loading;
  String? _errorMessage;
  List<Location> _locationPath = const [];
  List<String> _tagNames = const [];
  String? _pickedPhotoPath;
  DateTime? _reminderAt;
  String? _reminderMessage;
  bool _isSaving = false;
  bool _isDisposed = false;

  QuickAddStatus get status => _status;
  String? get errorMessage => _errorMessage;
  List<Location> get locationPath => _locationPath;
  Location? get selectedLocation =>
      _locationPath.isEmpty ? null : _locationPath.last;
  List<String> get tagNames => _tagNames;
  bool get hasPhoto => _pickedPhotoPath != null;

  /// The picked image, shown as a preview until the item is saved.
  String? get pickedPhotoPath => _pickedPhotoPath;
  bool get hasReminder => _reminderAt != null;
  DateTime? get reminderAt => _reminderAt;
  bool get isSaving => _isSaving;

  Future<void> load() async {
    _status = QuickAddStatus.loading;
    _errorMessage = null;
    _notify();
    try {
      final locationId = initialLocationId;
      _locationPath = locationId == null
          ? const []
          : await _locations.getLocationPath(locationId);
      _status = QuickAddStatus.ready;
    } on Failure catch (failure) {
      _status = QuickAddStatus.error;
      _errorMessage = failure.message;
    }
    _notify();
  }

  void selectLocation(List<Location> path) {
    _locationPath = path;
    _notify();
  }

  void addTag(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final display = trimmed.startsWith('#')
        ? trimmed.substring(1).trim()
        : trimmed;
    if (display.isEmpty) return;
    if (_tagNames.any((tag) => tag.toLowerCase() == display.toLowerCase())) {
      return;
    }
    _tagNames = [..._tagNames, display];
    _notify();
  }

  void removeTag(String name) {
    _tagNames = [
      for (final tag in _tagNames)
        if (tag.toLowerCase() != name.toLowerCase()) tag,
    ];
    _notify();
  }

  Future<String?> pickPhoto(PhotoSource source) async {
    try {
      final path = await _photoPicker.pickPhoto(source);
      if (path == null) return null;
      _pickedPhotoPath = path;
      _notify();
      return null;
    } on Failure catch (failure) {
      return failure.message;
    }
  }

  void clearPhoto() {
    _pickedPhotoPath = null;
    _notify();
  }

  void setReminder({required DateTime scheduledAt, String? message}) {
    _reminderAt = scheduledAt;
    _reminderMessage = message;
    _notify();
  }

  void clearReminder() {
    _reminderAt = null;
    _reminderMessage = null;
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
      final item = await _items.createItem(
        name: name,
        locationId: location.id,
        notes: notes,
      );
      if (_tagNames.isNotEmpty) {
        await _tags.setItemTags(item.id, _tagNames);
      }
      final photoPath = _pickedPhotoPath;
      if (photoPath != null) {
        await _items.setItemPhoto(item.id, sourcePath: photoPath);
      }
      final reminderAt = _reminderAt;
      if (reminderAt != null) {
        await _reminders.createReminder(
          itemId: item.id,
          scheduledAt: reminderAt,
          message: _reminderMessage,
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
