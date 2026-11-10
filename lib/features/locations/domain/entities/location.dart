/// A physical place where things are stored, e.g. Home > Bedroom > Wardrobe.
///
/// Root locations have no [parentId].
class Location {
  const Location({
    required this.id,
    required this.name,
    required this.parentId,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? parentId;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  bool operator ==(Object other) =>
      other is Location &&
      other.id == id &&
      other.name == name &&
      other.parentId == parentId &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, name, parentId, createdAt, updatedAt);

  @override
  String toString() => 'Location(id: $id, name: $name, parentId: $parentId)';
}
