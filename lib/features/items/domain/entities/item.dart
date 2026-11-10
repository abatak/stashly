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
  });

  final String id;
  final String name;
  final String? notes;
  final String locationId;

  /// Reference to the item's photo in Stashly's own photo storage, or null
  /// when the item has no photo. It is not a device path; use
  /// `ItemRepository.findPhotoFile` to locate the file.
  final String? photoPath;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  bool operator ==(Object other) =>
      other is Item &&
      other.id == id &&
      other.name == name &&
      other.notes == notes &&
      other.locationId == locationId &&
      other.photoPath == photoPath &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      Object.hash(id, name, notes, locationId, photoPath, createdAt, updatedAt);

  @override
  String toString() => 'Item(id: $id, name: $name, locationId: $locationId)';
}
