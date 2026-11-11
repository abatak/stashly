/// Route paths used with GoRouter. Screens navigate through these helpers
/// instead of building paths themselves.
abstract final class AppRoutes {
  static const String home = '/';
  static const String onboarding = '/onboarding';
  static const String language = '/settings/language';
  static const String locations = '/locations';
  static const String history = '/history';
  static const String newItem = '/items/new';
  static const String quickAdd = '/items/quick';
  static const String item = '/items/:itemId';
  static const String editItem = '/items/:itemId/edit';
  static const String search = '/search';
  static const String settings = '/settings';
  static const String scan = '/scan';
  static const String trash = '/settings/trash';
  static const String backup = '/settings/backup';

  static String locationPath(String locationId) => '/locations/$locationId';

  static String newItemPath({required String locationId}) => Uri(
    path: newItem,
    queryParameters: {'locationId': locationId},
  ).toString();

  static String quickAddPath({String? locationId}) {
    if (locationId == null) return quickAdd;
    return Uri(
      path: quickAdd,
      queryParameters: {'locationId': locationId},
    ).toString();
  }

  static String itemPath(String itemId) => '/items/$itemId';

  /// Search, optionally showing only items with [status] (its stored name).
  static String searchPath({String? status}) => status == null
      ? search
      : Uri(path: search, queryParameters: {'status': status}).toString();

  static String editItemPath(String itemId) => '/items/$itemId/edit';
}
