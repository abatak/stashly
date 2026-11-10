/// What is stored directly inside a location.
class LocationContents {
  const LocationContents({
    required this.childLocationCount,
    required this.itemCount,
    this.trashedItemCount = 0,
  });

  final int childLocationCount;
  final int itemCount;

  /// Items from this location that are in the trash. They do not block
  /// deleting the location but are deleted with it.
  final int trashedItemCount;

  bool get isEmpty => childLocationCount == 0 && itemCount == 0;
}
