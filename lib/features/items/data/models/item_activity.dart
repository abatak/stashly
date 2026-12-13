import 'item_event.dart';

/// One history event together with the item it belongs to, for the
/// app-wide activity list.
class ItemActivity {
  const ItemActivity({
    required this.event,
    required this.itemName,
    required this.isTrashed,
  });

  final ItemEvent event;
  final String itemName;

  /// The item is in the trash now (not necessarily when the event happened).
  final bool isTrashed;
}
