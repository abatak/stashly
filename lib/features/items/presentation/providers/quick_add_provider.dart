import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/errors/failures.dart';
import '../../../locations/data/models/location.dart';
import '../../../locations/data/repositories/location_repository.dart';
import '../../../reminders/data/repositories/reminder_service.dart';
import '../../../tags/data/repositories/tag_repository.dart';
import '../../data/repositories/item_repository.dart';
import '../../data/datasources/photo_labeler.dart';
import '../../data/datasources/photo_picker.dart';
import '../../../../core/utils/load_status.dart';

/// Creates an item and optionally its tags, photo and reminder in one step.
class QuickAddProvider extends ChangeNotifier {
  QuickAddProvider(
    this._items,
    this._locations,
    this._tags,
    this._photoPicker,
    this._reminders, {
    this.initialLocationId,
    this._labeler,
  });

  final ItemRepository _items;
  final LocationRepository _locations;
  final TagRepository _tags;
  final PhotoPicker _photoPicker;
  final ReminderService _reminders;
  final PhotoLabeler? _labeler;
  final String? initialLocationId;

  LoadStatus _status = LoadStatus.loading;
  String? _errorMessage;
  List<Location> _locationPath = const [];
  List<String> _tagNames = const [];
  String? _pickedPhotoPath;
  List<String> _nameSuggestions = const [];
  DateTime? _reminderAt;
  String? _reminderMessage;
  bool _isSaving = false;
  bool _isDisposed = false;

  LoadStatus get status => _status;
  String? get errorMessage => _errorMessage;
  List<Location> get locationPath => _locationPath;
  Location? get selectedLocation =>
      _locationPath.isEmpty ? null : _locationPath.last;
  List<String> get tagNames => _tagNames;
  bool get hasPhoto => _pickedPhotoPath != null;

  /// The picked image, shown as a preview until the item is saved.
  String? get pickedPhotoPath => _pickedPhotoPath;

  /// Names recognised in the picked photo, best first; tapping one fills
  /// in the item name.
  List<String> get nameSuggestions => _nameSuggestions;
  DateTime? get reminderAt => _reminderAt;
  bool get isSaving => _isSaving;

  Future<void> load() async {
    _status = LoadStatus.loading;
    _errorMessage = null;
    _notify();
    try {
      final locationId = initialLocationId;
      _locationPath = locationId == null
          ? const []
          : await _locations.getLocationPath(locationId);
      _status = LoadStatus.ready;
    } on Failure catch (failure) {
      _status = LoadStatus.error;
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
      _nameSuggestions = const [];
      _notify();
      unawaited(_suggestNames(path));
      return null;
    } on Failure catch (failure) {
      return failure.message;
    }
  }

  Future<void> _suggestNames(String path) async {
    final labeler = _labeler;
    if (labeler == null) return;
    final names = await labeler.suggestNames(path);
    // Ignore an answer for a photo that was replaced or removed meanwhile.
    if (_pickedPhotoPath != path) return;
    _nameSuggestions = names;
    _notify();
  }

  void clearPhoto() {
    _pickedPhotoPath = null;
    _nameSuggestions = const [];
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
