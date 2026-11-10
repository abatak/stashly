import 'package:flutter/foundation.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/item.dart';
import '../../domain/entities/item_event.dart';
import '../../domain/repositories/item_repository.dart';
import '../../domain/repositories/item_status_repository.dart';

enum ItemStatusLoad { loading, ready, error }

/// The item's status (in place, lent, missing) and its history.
class ItemStatusProvider extends ChangeNotifier {
  ItemStatusProvider(
    this._status,
    this._items, {
    required this.itemId,
    this.historyPreview = 5,
  });

  final ItemStatusRepository _status;
  final ItemRepository _items;
  final String itemId;

  /// How many history events show before "Show all".
  final int historyPreview;

  ItemStatusLoad _load = ItemStatusLoad.loading;
  Item? _item;
  List<ItemEvent> _history = const [];
  bool _hasMoreHistory = false;
  bool _showAllHistory = false;
  bool _isBusy = false;
  String? _errorMessage;
  bool _disposed = false;

  ItemStatusLoad get load => _load;
  Item? get item => _item;
  List<ItemEvent> get history => _history;
  bool get hasMoreHistory => _hasMoreHistory;
  bool get showAllHistory => _showAllHistory;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;

  Future<void> reload() async {
    try {
      _item = await _items.getItemById(itemId);
      final events = await _status.getHistory(
        itemId,
        limit: _showAllHistory ? null : historyPreview + 1,
      );
      _hasMoreHistory = !_showAllHistory && events.length > historyPreview;
      _history = _hasMoreHistory
          ? events.take(historyPreview).toList()
          : events;
      _load = ItemStatusLoad.ready;
      _errorMessage = null;
    } on Failure catch (failure) {
      _load = ItemStatusLoad.error;
      _errorMessage = failure.message;
    }
    _notify();
  }

  Future<void> toggleHistory() {
    _showAllHistory = !_showAllHistory;
    return reload();
  }

  /// Each action returns null on success, otherwise a message to show.
  Future<String?> lend({required String to, DateTime? until}) =>
      _run(() => _status.lendItem(itemId, to: to, until: until));

  Future<String?> markReturned() => _run(() => _status.markReturned(itemId));

  Future<String?> markMissing() => _run(() => _status.markMissing(itemId));

  Future<String?> markFound({String? movedToLocationId}) => _run(
    () => _status.markFound(itemId, movedToLocationId: movedToLocationId),
  );

  Future<String?> _run(Future<Object?> Function() action) async {
    if (_isBusy) return null;
    _isBusy = true;
    _notify();
    try {
      await action();
      await reload();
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
