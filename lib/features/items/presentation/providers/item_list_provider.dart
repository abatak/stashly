import 'package:flutter/foundation.dart';

import '../../../../core/errors/failures.dart';
import '../../../tags/data/models/tag.dart';
import '../../../tags/data/repositories/tag_repository.dart';
import '../../data/models/item.dart';
import '../../data/repositories/item_photo_repository.dart';
import '../../data/repositories/item_repository.dart';
import 'cover_photo_files.dart';
import '../../../../core/utils/load_status.dart';

/// Items stored directly in one location.
class ItemListProvider extends ChangeNotifier {
  ItemListProvider(
    this._repository,
    this._tags, {
    required this.locationId,
    this._photos,
  });

  final ItemRepository _repository;
  final TagRepository _tags;
  final ItemPhotoRepository? _photos;
  final String locationId;

  LoadStatus _status = LoadStatus.loading;
  String? _errorMessage;
  List<Item> _items = const [];
  Map<String, List<Tag>> _tagsByItem = const {};
  Map<String, String> _photoFiles = const {};
  bool _isDisposed = false;

  LoadStatus get status => _status;
  String? get errorMessage => _errorMessage;
  List<Item> get items => _items;
  List<Tag> tagsFor(String itemId) => _tagsByItem[itemId] ?? const [];

  /// The cover photo file for the list thumbnail, if there is one.
  String? photoFileFor(String itemId) => _photoFiles[itemId];

  /// Shows the loading state only when nothing has been loaded yet, so
  /// refreshing after returning from another screen does not flash.
  Future<void> load() async {
    if (_status != LoadStatus.ready) {
      _status = LoadStatus.loading;
      _errorMessage = null;
      _notify();
    }

    try {
      final items = await _repository.getItemsByLocation(locationId);
      final tags = await _tags.getTagsForItems({
        for (final item in items) item.id,
      });
      final photoFiles = await loadCoverPhotoFiles(_photos, items);
      _items = items;
      _tagsByItem = tags;
      _photoFiles = photoFiles;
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
