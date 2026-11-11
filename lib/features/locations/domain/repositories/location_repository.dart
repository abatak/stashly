import '../entities/location.dart';
import '../entities/location_contents.dart';
import '../entities/location_summary.dart';

/// Persistence contract for locations, independent of any storage technology.
///
/// Methods throw a failure (validation, not found or database) when the
/// operation cannot be completed.
abstract interface class LocationRepository {
  /// Creates a location under [parentId], or a root location when null.
  Future<Location> createLocation({required String name, String? parentId});

  Future<Location?> getLocationById(String id);

  /// Direct children of [parentId]; root locations when [parentId] is null.
  Future<List<Location>> getChildLocations(String? parentId);

  /// [getChildLocations] with how much each one holds.
  Future<List<LocationSummary>> getChildSummaries(String? parentId);

  Future<List<Location>> getAllLocations();

  Future<int> countLocations();

  /// The location and its ancestors ordered from the root down to [id];
  /// empty when the location does not exist.
  Future<List<Location>> getLocationPath(String id);

  /// [getLocationPath] for several locations at once, keyed by location id.
  /// Locations that do not exist are left out.
  Future<Map<String, List<Location>>> getLocationPaths(Set<String> ids);

  /// Counts the sub-locations and items stored directly in [id].
  Future<LocationContents> getLocationContents(String id);

  /// Renames and/or moves a location. Passing a null [parentId] makes it a
  /// root location.
  Future<Location> updateLocation(
    String id, {
    required String name,
    required String? parentId,
  });

  /// Only empty locations (no sub-locations and no items) can be deleted.
  Future<void> deleteLocation(String id);
}
