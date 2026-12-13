/// What happened to an item, for its history timeline.
enum ItemEventKind {
  created,
  moved,
  lent,
  returned,
  missing,
  found,
  trashed,
  restored;

  static ItemEventKind? parse(String value) {
    for (final kind in values) {
      if (kind.name == value) return kind;
    }
    return null;
  }
}

/// One entry in an item's history.
///
/// Location paths are stored as text at the time of the event, so the
/// history stays readable after a location is renamed or deleted.
class ItemEvent {
  const ItemEvent({
    required this.id,
    required this.itemId,
    required this.kind,
    required this.at,
    this.fromPath,
    this.toPath,
    this.person,
    this.until,
  });

  final int id;
  final String itemId;
  final ItemEventKind kind;
  final DateTime at;

  /// Where the item was, for [ItemEventKind.moved].
  final String? fromPath;

  /// Where the item went ([ItemEventKind.moved]) or where it was created
  /// or found.
  final String? toPath;

  /// Who borrowed it, for [ItemEventKind.lent].
  final String? person;

  /// When a lent item is due back, if given.
  final DateTime? until;
}
