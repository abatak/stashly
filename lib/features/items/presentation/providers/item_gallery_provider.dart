import 'package:flutter/foundation.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/item_photo.dart';
import '../../domain/repositories/item_photo_repository.dart';
import '../../domain/services/photo_picker.dart';

enum ItemGalleryStatus { loading, ready, error }

/// A photo with its file on this device, or null when the file is gone.
class GalleryPhoto {
  const GalleryPhoto({required this.photo, required this.file});

  final ItemPhoto photo;
  final String? file;

  bool get isMissing => file == null;
}

/// The item's photos, cover first, and adding, removing or reordering them.
class ItemGalleryProvider extends ChangeNotifier {
  ItemGalleryProvider(this._photos, this._picker, {required this.itemId});

  final ItemPhotoRepository _photos;
  final PhotoPicker _picker;
  final String itemId;

  ItemGalleryStatus _status = ItemGalleryStatus.loading;
  List<GalleryPhoto> _gallery = const [];
  String? _errorMessage;
  bool _isBusy = false;
  bool _disposed = false;

  ItemGalleryStatus get status => _status;
  List<GalleryPhoto> get photos => _gallery;
  String? get errorMessage => _errorMessage;
  bool get isBusy => _isBusy;
  bool get canAddMore => _gallery.length < maxPhotosPerItem;

  Future<void> load() async {
    try {
      final photos = await _photos.getItemPhotos(itemId);
      final files = await _photos.findPhotoFiles({
        for (final photo in photos) photo.path,
      });
      _gallery = [
        for (final photo in photos)
          GalleryPhoto(photo: photo, file: files[photo.path]),
      ];
      _status = ItemGalleryStatus.ready;
      _errorMessage = null;
    } on Failure catch (failure) {
      _status = ItemGalleryStatus.error;
      _errorMessage = failure.message;
    }
    _notify();
  }

  /// Picks a photo from [source] and adds it. Cancelling is not an error.
  /// Returns null on success or cancel, otherwise a message to show.
  Future<String?> add(PhotoSource source) => _run(() async {
    final picked = await _picker.pickPhoto(source);
    if (picked == null) return;
    await _photos.addItemPhoto(itemId, sourcePath: picked);
  });

  Future<String?> remove(String photoId) =>
      _run(() => _photos.removeItemPhoto(itemId, photoId));

  Future<String?> makeCover(String photoId) =>
      _run(() => _photos.setCoverPhoto(itemId, photoId));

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
