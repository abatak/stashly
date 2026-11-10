import 'item_status.dart';

export 'item_status.dart';

/// Something the user wants to remember the location of.
class Item {
  const Item({
    required this.id,
    required this.name,
    required this.notes,
    required this.locationId,
    required this.photoPath,
    required this.createdAt,
    required this.updatedAt,
    this.status = ItemStatus.inPlace,
    this.lentTo,
    this.lentUntil,
    this.deletedAt,
  });

  final String id;
  final String name;
  final String? notes;
  final String locationId;

  /// Reference to the item's cover (first) photo in Stashly's own photo
  /// storage, or null when the item has no photo. It is not a device path;
  /// use `ItemRepository.findPhotoFile` to locate the file.
  final String? photoPath;
  final DateTime createdAt;
  final DateTime updatedAt;

  final ItemStatus status;

  /// Who has the item while [status] is [ItemStatus.lent].
  final String? lentTo;

  /// When a lent item is due back, if a date was given.
  final DateTime? lentUntil;

  /// When the item was moved to the trash; null for active items.
  final DateTime? deletedAt;

  bool get isTrashed => deletedAt != null;

  @override
  bool operator ==(Object other) =>
      other is Item &&
      other.id == id &&
      other.name == name &&
      other.notes == notes &&
      other.locationId == locationId &&
      other.photoPath == photoPath &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.status == status &&
      other.lentTo == lentTo &&
      other.lentUntil == lentUntil &&
      other.deletedAt == deletedAt;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    notes,
    locationId,
    photoPath,
    createdAt,
    updatedAt,
    status,
    lentTo,
    lentUntil,
    deletedAt,
  );

  @override
  String toString() => 'Item(id: $id, name: $name, locationId: $locationId)';
}
