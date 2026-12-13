/// A one-off notification the user asked for about an item.
class Reminder {
  const Reminder({
    required this.id,
    required this.itemId,
    required this.scheduledAt,
    required this.message,
    required this.createdAt,
  });

  /// Also identifies the reminder's notification on the device.
  final int id;
  final String itemId;
  final DateTime scheduledAt;

  /// The user's own text, or null to use the default reminder text.
  final String? message;
  final DateTime createdAt;

  @override
  bool operator ==(Object other) =>
      other is Reminder &&
      other.id == id &&
      other.itemId == itemId &&
      other.scheduledAt == scheduledAt &&
      other.message == message &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, itemId, scheduledAt, message, createdAt);

  @override
  String toString() =>
      'Reminder(id: $id, itemId: $itemId, scheduledAt: $scheduledAt)';
}
