import 'package:flutter/material.dart';

import '../../../core/error/failures.dart';
import '../../../core/state/data_changes.dart';
import '../../../core/widgets/feedback_messages.dart';
import '../../items/domain/repositories/item_repository.dart';
import '../../reminders/domain/services/reminder_service.dart';

/// Brings an item back from the trash, turns its reminders back on and
/// tells open screens to reload. Used by Undo after the item's own page
/// has already closed.
Future<void> restoreFromTrash({
  required ItemRepository items,
  required ReminderService reminders,
  required DataChanges changes,
  required ScaffoldMessengerState messenger,
  required String itemId,
  required String successMessage,
  required String Function(String message) localize,
}) async {
  try {
    await items.restoreItem(itemId);
  } on Failure catch (failure) {
    messenger.showMessage(localize(failure.message));
    return;
  }
  await reminders.rescheduleForItem(itemId);
  changes.changed();
  messenger.showMessage(successMessage);
}
