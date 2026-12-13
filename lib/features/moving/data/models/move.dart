/// A move: a top-level place holding numbered boxes, from packing until
/// everything is unpacked.
class Move {
  const Move({
    required this.id,
    required this.name,
    required this.boxCount,
    required this.unpackedCount,
    required this.itemCount,
  });

  /// The id of the move's place; its boxes are places inside it.
  final String id;
  final String name;
  final int boxCount;
  final int unpackedCount;

  /// Items in all of the move's boxes.
  final int itemCount;

  bool get isDone => boxCount > 0 && unpackedCount == boxCount;

  @override
  bool operator ==(Object other) =>
      other is Move &&
      other.id == id &&
      other.name == name &&
      other.boxCount == boxCount &&
      other.unpackedCount == unpackedCount &&
      other.itemCount == itemCount;

  @override
  int get hashCode => Object.hash(id, name, boxCount, unpackedCount, itemCount);
}

/// One numbered moving box. It is an ordinary place, so items, search and
/// QR labels work as everywhere else.
class MoveBox {
  const MoveBox({
    required this.id,
    required this.number,
    required this.name,
    required this.itemCount,
    required this.unpackedAt,
    this.hasPlaces = false,
  });

  final String id;
  final int number;
  final String name;
  final int itemCount;
  final DateTime? unpackedAt;

  /// The box holds places of its own (for example a bag inside it).
  final bool hasPlaces;

  bool get isUnpacked => unpackedAt != null;

  /// Nothing in it at all: what "Remove empty boxes" removes once unpacked.
  bool get isEmpty => itemCount == 0 && !hasPlaces;

  @override
  bool operator ==(Object other) =>
      other is MoveBox &&
      other.id == id &&
      other.number == number &&
      other.name == name &&
      other.itemCount == itemCount &&
      other.unpackedAt == unpackedAt &&
      other.hasPlaces == hasPlaces;

  @override
  int get hashCode =>
      Object.hash(id, number, name, itemCount, unpackedAt, hasPlaces);
}
