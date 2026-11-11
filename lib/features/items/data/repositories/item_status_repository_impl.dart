import '../../../../core/database/database_errors.dart';
import '../../../../core/database/record_metadata.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/item.dart';
import '../../domain/entities/item_activity.dart';
import '../../domain/entities/item_event.dart';
import '../../domain/repositories/item_status_repository.dart';
import '../datasources/item_event_local_data_source.dart';
import '../datasources/item_local_data_source.dart';

class ItemStatusRepositoryImpl implements ItemStatusRepository {
  ItemStatusRepositoryImpl(
    this._items,
    this._events, {
    this._clock = systemClock,
  });

  final ItemLocalDataSource _items;
  final ItemEventLocalDataSource _events;
  final Clock _clock;

  static const String _logName = 'ItemStatusRepository';
  static const _notFound = NotFoundFailure('This item no longer exists.');
  static const String _saveFailed = 'Stashly could not update the item.';

  @override
  Future<Item> lendItem(String id, {required String to, DateTime? until}) {
    final person = to.trim();
    if (person.isEmpty) {
      throw const ValidationFailure('Enter who has the item.');
    }
    return _setStatus(
      id,
      status: ItemStatus.lent,
      lentTo: person,
      lentUntil: until,
      event: ItemEventKind.lent,
    );
  }

  @override
  Future<Item> markReturned(String id) =>
      _setStatus(id, status: ItemStatus.inPlace, event: ItemEventKind.returned);

  @override
  Future<Item> markMissing(String id) =>
      _setStatus(id, status: ItemStatus.missing, event: ItemEventKind.missing);

  @override
  Future<Item> markFound(String id, {String? movedToLocationId}) async {
    if (movedToLocationId != null) {
      await guardDatabaseCall(
        () async {
          final rows = await _items.updateLocation(
            id,
            locationId: movedToLocationId,
            updatedAt: _clock(),
          );
          if (rows == 0) throw _notFound;
        },
        logName: _logName,
        failureMessage: _saveFailed,
        mapError: (error) => error.isForeignKeyViolation
            ? const ValidationFailure('The selected location no longer exists.')
            : null,
      );
    }
    return _setStatus(
      id,
      status: ItemStatus.inPlace,
      event: ItemEventKind.found,
    );
  }

  @override
  Future<List<ItemEvent>> getHistory(String id, {int? limit}) =>
      guardDatabaseCall(
        () => _events.findForItem(id, limit: limit),
        logName: _logName,
        failureMessage: 'Stashly could not load the history.',
      );

  @override
  Future<List<ItemActivity>> getRecentActivity({int limit = 200}) =>
      guardDatabaseCall(
        () => _events.findRecent(limit: limit),
        logName: _logName,
        failureMessage: 'Stashly could not load the history.',
      );

  @override
  Future<int> countLentItems() => guardDatabaseCall(
    () => _items.countWithStatus(ItemStatus.lent),
    logName: _logName,
    failureMessage: 'Stashly could not load the items.',
  );

  @override
  Future<int> countMissingItems() => guardDatabaseCall(
    () => _items.countWithStatus(ItemStatus.missing),
    logName: _logName,
    failureMessage: 'Stashly could not load the items.',
  );

  Future<Item> _setStatus(
    String id, {
    required ItemStatus status,
    required ItemEventKind event,
    String? lentTo,
    DateTime? lentUntil,
  }) => guardDatabaseCall(
    () async {
      final rows = await _items.updateStatus(
        id,
        status: status,
        lentTo: lentTo,
        lentUntil: lentUntil,
        now: _clock(),
        event: event,
      );
      final updated = await _items.findById(id);
      if (rows == 0 || updated == null) throw _notFound;
      return updated;
    },
    logName: _logName,
    failureMessage: _saveFailed,
  );
}
