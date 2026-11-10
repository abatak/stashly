import 'entities/location.dart';

/// For example "Home → Office → Desk → Drawer 2".
String formatLocationPath(List<Location> path) =>
    path.map((location) => location.name).join(' → ');
