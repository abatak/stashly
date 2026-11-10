/// One photo of an item. The photo at position 0 is the cover shown in
/// lists.
class ItemPhoto {
  const ItemPhoto({
    required this.id,
    required this.itemId,
    required this.path,
    required this.position,
    required this.createdAt,
  });

  final String id;
  final String itemId;

  /// Reference in Stashly's photo storage, not a device path.
  final String path;
  final int position;
  final DateTime createdAt;

  bool get isCover => position == 0;
}
