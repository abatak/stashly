import 'package:flutter/foundation.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/tag.dart';
import '../../domain/repositories/tag_repository.dart';

enum ItemTagsStatus { loading, ready, error }

/// Tags assigned to one item.
class ItemTagsProvider extends ChangeNotifier {
  ItemTagsProvider(this._repository, {required this.itemId});

  final TagRepository _repository;
  final String itemId;

  ItemTagsStatus _status = ItemTagsStatus.loading;
  String? _errorMessage;
  List<Tag> _tags = const [];
  bool _isBusy = false;
  bool _isDisposed = false;

  ItemTagsStatus get status => _status;
  String? get errorMessage => _errorMessage;
  List<Tag> get tags => _tags;
  bool get isBusy => _isBusy;

  Future<void> load() async {
    if (_status != ItemTagsStatus.ready) {
      _status = ItemTagsStatus.loading;
      _errorMessage = null;
      _notify();
    }
    try {
      _tags = await _repository.getTagsForItem(itemId);
      _status = ItemTagsStatus.ready;
    } on Failure catch (failure) {
      _status = ItemTagsStatus.error;
      _errorMessage = failure.message;
    }
    _notify();
  }

  Future<String?> add(String name) => _run(() async {
    final tag = await _repository.addTagToItem(itemId, name);
    if (_tags.any((existing) => existing.id == tag.id)) return;
    _tags = [..._tags, tag]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  });

  Future<String?> remove(Tag tag) => _run(() async {
    await _repository.removeTagFromItem(itemId, tag.id);
    _tags = [
      for (final existing in _tags)
        if (existing.id != tag.id) existing,
    ];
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
