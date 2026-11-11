import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/async/parallel.dart';
import '../../../../core/error/failures.dart';
import '../../../items/domain/entities/item.dart';
import '../../../items/domain/repositories/item_photo_repository.dart';
import '../../../items/domain/repositories/item_repository.dart';
import '../../../items/presentation/cover_photo_files.dart';
import '../../../locations/domain/entities/location.dart';
import '../../../locations/domain/repositories/location_repository.dart';
import '../../../tags/domain/entities/tag.dart';
import '../../../tags/domain/repositories/tag_repository.dart';

/// A matching item, where it is stored, and its tags.
class ItemSearchResult {
  const ItemSearchResult({
    required this.item,
    required this.locationPath,
    this.tags = const [],
    this.photoFile,
  });

  final Item item;

  /// The cover photo file for the thumbnail, if there is one.
  final String? photoFile;

  /// From the root down to the item's location; empty when the location
  /// could not be found.
  final List<Location> locationPath;
  final List<Tag> tags;
}

enum SearchStatus { idle, loading, ready, error }

/// Searches items by name or tag while the user types, with optional tag
/// and status filters.
class SearchProvider extends ChangeNotifier {
  SearchProvider(
    this._itemRepository,
    this._locationRepository,
    this._tagRepository, {
    this.debounce = defaultDebounce,
    this._photos,
  });

  /// Waiting this long after the last keystroke avoids one query per letter.
  static const Duration defaultDebounce = Duration(milliseconds: 300);

  final ItemRepository _itemRepository;
  final LocationRepository _locationRepository;
  final TagRepository _tagRepository;
  final ItemPhotoRepository? _photos;
  final Duration debounce;

  SearchStatus _status = SearchStatus.idle;
  String _query = '';
  String? _selectedTagId;
  ItemStatus? _selectedStatus;
  bool _hasPhoto = false;
  List<Tag> _availableTags = const [];
  List<ItemSearchResult> _results = const [];
  String? _errorMessage;
  Timer? _debounceTimer;
  int _latestSearchId = 0;
  bool _isDisposed = false;

  SearchStatus get status => _status;

  /// The trimmed query of the latest search.
  String get query => _query;
  String? get selectedTagId => _selectedTagId;
  ItemStatus? get selectedStatus => _selectedStatus;

  /// Whether only items with a photo are shown.
  bool get hasPhoto => _hasPhoto;
  List<Tag> get availableTags => _availableTags;
  List<ItemSearchResult> get results => _results;
  String? get errorMessage => _errorMessage;

  bool get hasActiveFilter =>
      _selectedTagId != null || _selectedStatus != null || _hasPhoto;

  Future<void> loadTags() async {
    try {
      _availableTags = await _tagRepository.getAllTags();
      _notify();
    } on Failure {
      _availableTags = const [];
    }
  }

  /// Searches [text] once the user stops typing for [debounce].
  void updateQuery(String text) {
    _debounceTimer?.cancel();
    final query = text.trim();
    if (query.isEmpty && !hasActiveFilter) {
      _resetQuery();
      return;
    }
    if (query == _query && _status != SearchStatus.error) return;
    _debounceTimer = Timer(debounce, () => _search(query));
  }

  /// Searches [text] right away, e.g. when the keyboard's search key is used.
  Future<void> searchNow(String text) {
    _debounceTimer?.cancel();
    final query = text.trim();
    if (query.isEmpty && !hasActiveFilter) {
      _resetQuery();
      return Future.value();
    }
    return _search(query);
  }

  Future<void> selectTag(String? tagId) {
    if (tagId == _selectedTagId) return Future.value();
    _selectedTagId = tagId;
    return _applyFilters();
  }

  /// Shows only lent or missing items, or every status when null.
  Future<void> selectStatus(ItemStatus? status) {
    if (status == _selectedStatus) return Future.value();
    _selectedStatus = status;
    return _applyFilters();
  }

  /// Shows only items with a photo, or every item when false.
  Future<void> selectHasPhoto(bool value) {
    if (value == _hasPhoto) return Future.value();
    _hasPhoto = value;
    return _applyFilters();
  }

  /// Turns every filter off ("All"), keeping the typed query.
  Future<void> clearFilters() {
    if (!hasActiveFilter) return Future.value();
    _selectedTagId = null;
    _selectedStatus = null;
    _hasPhoto = false;
    return _applyFilters();
  }

  Future<void> _applyFilters() {
    if (_query.isEmpty && !hasActiveFilter) {
      _resetQuery();
      return Future.value();
    }
    return _search(_query);
  }

  /// Runs the current query again, e.g. after items were changed elsewhere.
  Future<void> refresh() async {
    await loadTags();
    if (_query.isNotEmpty || hasActiveFilter) await _search(_query);
  }

  void clear() {
    _debounceTimer?.cancel();
    _latestSearchId++;
    _query = '';
    _selectedTagId = null;
    _selectedStatus = null;
    _hasPhoto = false;
    _results = const [];
    _errorMessage = null;
    _status = SearchStatus.idle;
    _notify();
  }

  void _resetQuery() {
    _debounceTimer?.cancel();
    _latestSearchId++;
    _query = '';
    _results = const [];
    _errorMessage = null;
    _status = SearchStatus.idle;
    _notify();
  }

  Future<void> _search(String query) async {
    final searchId = ++_latestSearchId;
    _query = query;
    _errorMessage = null;
    _status = SearchStatus.loading;
    _notify();

    try {
      final items = await _itemRepository.searchItems(
        query,
        tagId: _selectedTagId,
        status: _selectedStatus,
        hasPhoto: _hasPhoto,
      );
      final ids = {for (final item in items) item.id};
      final locationIds = {for (final item in items) item.locationId};
      final (paths, tags, photoFiles) = await parallel3(
        _locationRepository.getLocationPaths(locationIds),
        _tagRepository.getTagsForItems(ids),
        loadCoverPhotoFiles(_photos, items),
      );
      if (searchId != _latestSearchId) return;

      _results = [
        for (final item in items)
          ItemSearchResult(
            item: item,
            locationPath: paths[item.locationId] ?? const [],
            tags: tags[item.id] ?? const [],
            photoFile: photoFiles[item.id],
          ),
      ];
      _status = SearchStatus.ready;
    } on Failure catch (failure) {
      if (searchId != _latestSearchId) return;
      _status = SearchStatus.error;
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
    _debounceTimer?.cancel();
    super.dispose();
  }
}
