import 'location.dart';

/// A location with how much it holds, for overview cards.
class LocationSummary {
  const LocationSummary({
    required this.location,
    required this.itemCount,
    required this.childCount,
  });

  final Location location;

  /// Items (not in the trash) anywhere inside, sub-locations included.
  final int itemCount;

  /// Direct sub-locations ("spots").
  final int childCount;
}
