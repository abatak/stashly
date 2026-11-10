/// What is stored directly inside a location.
class LocationContents {
  const LocationContents({
    required this.childLocationCount,
    required this.itemCount,
  });

  final int childLocationCount;
  final int itemCount;

  bool get isEmpty => childLocationCount == 0 && itemCount == 0;
}
