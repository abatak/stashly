import 'package:flutter/foundation.dart';

import '../../../../core/async/parallel.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/location.dart';
import '../../domain/entities/location_contents.dart';
import '../../domain/entities/location_summary.dart';
import '../../domain/repositories/location_repository.dart';

enum LocationListStatus { loading, ready, error }

/// Outcome of checking whether a location can be deleted.
sealed class DeletionCheck {
  const DeletionCheck();
}

class DeletionAllowed extends DeletionCheck {
  const DeletionAllowed({this.trashedItemCount = 0});

  /// Trashed items that will be deleted for good with the location.
  final int trashedItemCount;
}

class DeletionBlocked extends DeletionCheck {
  const DeletionBlocked(this.contents);

  final LocationContents contents;
}

class DeletionCheckFailed extends DeletionCheck {
  const DeletionCheckFailed(this.message);

  final String message;
}

/// State for one level of the location hierarchy: the location being viewed
/// (or the root level when [locationId] is null) and its direct children.
class LocationListProvider extends ChangeNotifier {
  LocationListProvider(this._repository, {this.locationId});

  final LocationRepository _repository;
  final String? locationId;

  LocationListStatus _status = LocationListStatus.loading;
  String? _errorMessage;
  List<Location> _path = const [];
  List<Location> _children = const [];
  Map<String, LocationSummary> _summaries = const {};
  bool _isSaving = false;
  bool _isDisposed = false;

  LocationListStatus get status => _status;
  String? get errorMessage => _errorMessage;

  /// Ancestors and the current location, from the root down.
  List<Location> get path => _path;
  List<Location> get children => _children;

  /// How much each child holds, by location id.
  LocationSummary? summaryOf(String locationId) => _summaries[locationId];

  /// Null when viewing the root level.
  Location? get currentLocation => _path.isEmpty ? null : _path.last;

  Future<void> load() async {
    _status = LocationListStatus.loading;
    _errorMessage = null;
    _notify();

    try {
      final id = locationId;
      final (path, summaries) = await parallel2(
        id == null
            ? Future.value(const <Location>[])
            : _repository.getLocationPath(id),
        _repository.getChildSummaries(id),
      );
      if (id != null && path.isEmpty) {
        throw const NotFoundFailure('This location no longer exists.');
      }
      _path = path;
      _setChildren(summaries);
      _status = LocationListStatus.ready;
    } on Failure catch (failure) {
      _status = LocationListStatus.error;
      _errorMessage = failure.message;
    }
    _notify();
  }

  /// Returns null on success, otherwise a message to show to the user.
  Future<String?> createLocation(String name) =>
      _save(() => _repository.createLocation(name: name, parentId: locationId));

  /// Returns null on success, otherwise a message to show to the user.
  Future<String?> renameLocation(Location location, String name) => _save(
    () => _repository.updateLocation(
      location.id,
      name: name,
      parentId: location.parentId,
    ),
  );

  Future<DeletionCheck> checkDeletion(Location location) async {
    try {
      final contents = await _repository.getLocationContents(location.id);
      return contents.isEmpty
          ? DeletionAllowed(trashedItemCount: contents.trashedItemCount)
          : DeletionBlocked(contents);
    } on Failure catch (failure) {
      return DeletionCheckFailed(failure.message);
    }
  }

  /// Returns null on success, otherwise a message to show to the user.
  Future<String?> deleteLocation(Location location) =>
      _save(() => _repository.deleteLocation(location.id));

  Future<String?> _save(Future<void> Function() change) async {
    if (_isSaving) return 'Please wait until the current change is saved.';

    _isSaving = true;
    try {
      await change();
    } on Failure catch (failure) {
      return failure.message;
    } finally {
      _isSaving = false;
    }

    await _reloadChildren();
    return null;
  }

  Future<void> _reloadChildren() async {
    try {
      _setChildren(await _repository.getChildSummaries(locationId));
    } on Failure catch (failure) {
      _status = LocationListStatus.error;
      _errorMessage = failure.message;
    }
    _notify();
  }

  void _setChildren(List<LocationSummary> summaries) {
    _children = [for (final summary in summaries) summary.location];
    _summaries = {
      for (final summary in summaries) summary.location.id: summary,
    };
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
