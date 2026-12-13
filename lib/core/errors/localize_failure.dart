import '../localizations/app_localizations.dart';
import 'failures.dart';

/// Maps stored English failure copy to the current locale.
String localizeMessage(AppLocalizations l10n, String? message) {
  if (message == null || message.isEmpty) return l10n.somethingWentWrong;
  return _localized[message]?.call(l10n) ?? message;
}

String localizeFailure(AppLocalizations l10n, Object error) {
  if (error is Failure) return localizeMessage(l10n, error.message);
  return l10n.somethingWentWrong;
}

final Map<String, String Function(AppLocalizations)> _localized = {
  'Stashly could not open its local storage.': (l) => l.couldNotOpenStorage,
  'Something went wrong.': (l) => l.somethingWentWrong,
  'Stashly could not load your moves.': (l) => l.couldNotLoadMoves,
  'Stashly could not save the move.': (l) => l.couldNotSaveMove,
  'Enter a name for the move.': (l) => l.moveNameRequired,
  'Choose between 1 and 100 boxes.': (l) => l.moveBoxCountInvalid,
  'A move can have up to 300 boxes.': (l) => l.moveTooManyBoxes,
  'Stashly could not start up.': (l) => l.couldNotStartUp,
  'This item no longer exists.': (l) => l.itemNoLongerExists,
  'Stashly could not restore the item.': (l) => l.couldNotRestoreItem,
  'Enter who has the item.': (l) => l.enterBorrower,
  'This file isn’t a Stashly backup.': (l) => l.notABackup,
  'This backup is from a newer version of Stashly. Update the app first.': (
    l,
  ) => l.newerBackup,
  'Stashly could not create the backup.': (l) => l.createBackupFailed,
  'Stashly could not restore the backup. Your data was not changed.': (l) =>
      l.restoreBackupFailed,
  'This item already has 8 photos.': (l) => l.maxPhotosReached,
  'Stashly could not update the item.': (l) => l.couldNotUpdateItem,
  'Stashly could not load the history.': (l) => l.couldNotLoadHistory,
  'Stashly could not load the trash.': (l) => l.couldNotLoadTrashMessage,
  'This location no longer exists.': (l) => l.locationNoLongerExists,
  'This reminder no longer exists.': (l) => l.reminderNoLongerExists,
  'Enter a name for the item.': (l) => l.enterItemName,
  'Enter a name for the location.': (l) => l.enterLocationName,
  'Enter a tag name.': (l) => l.enterTagName,
  'Tag names can be at most 32 characters.': (l) => l.tagNameTooLong,
  'A tag with this name already exists.': (l) => l.tagAlreadyExists,
  'The selected location no longer exists.': (l) => l.selectedLocationGone,
  'A location cannot be moved inside itself.': (l) =>
      l.cannotMoveLocationInsideItself,
  'Move or delete everything inside this location first.': (l) =>
      l.moveOrDeleteInsideFirst,
  'A location with this name already exists here.': (l) =>
      l.locationNameExistsHere,
  'The selected parent location no longer exists.': (l) => l.parentLocationGone,
  'Choose a time in the future.': (l) => l.chooseTimeInFuture,
  'Notifications are disabled. Enable notifications in Settings to '
      'receive reminders.': (l) =>
      l.notificationsDisabled,
  'Camera access is required to take a photo. You can allow access '
      'in Settings or choose a photo from your gallery.': (l) =>
      l.cameraAccessRequired,
  'Photo access is required to choose a photo. You can allow access '
      'in Settings or take a photo instead.': (l) =>
      l.photoAccessRequired,
  'No camera is available. Choose a photo from your gallery instead.': (l) =>
      l.noCameraAvailable,
  'This image can’t be used. Choose a different photo.': (l) => l.invalidImage,
  'Stashly could not get the photo.': (l) => l.couldNotGetPhoto,
  'This photo can’t be used. Choose a different one.': (l) =>
      l.invalidPhotoFile,
  'Microphone permission is required for voice input.': (l) =>
      l.microphonePermissionMessage,
  'Voice input isn’t available on this device. You can still type.': (l) =>
      l.speechUnavailableMessage,
  'Stashly couldn’t hear that. Try again or type instead.': (l) =>
      l.speechFailedMessage,
  'Reminders aren’t available on this device right now.': (l) =>
      l.remindersUnavailable,
  'Stashly could not update the reminder notification. Try again.': (l) =>
      l.couldNotUpdateReminderNotification,
  'Stashly could not save the item.': (l) => l.couldNotSaveItem,
  'Stashly could not load the item.': (l) => l.couldNotLoadItem,
  'Stashly could not load the items.': (l) => l.couldNotLoadItemsGeneric,
  'Stashly could not search your items.': (l) => l.couldNotSearchItems,
  'Stashly could not move the item.': (l) => l.couldNotMoveItem,
  'Stashly could not delete the item.': (l) => l.couldNotDeleteItem,
  'Stashly could not save the photo.': (l) => l.couldNotSavePhoto,
  'Stashly could not load the photo.': (l) => l.couldNotLoadPhoto,
  'Stashly could not save the location.': (l) => l.couldNotSaveLocation,
  'Stashly could not load the location.': (l) => l.couldNotLoadLocation,
  'Stashly could not load the locations.': (l) =>
      l.couldNotLoadLocationsGeneric,
  'Stashly could not delete the location.': (l) => l.couldNotDeleteLocation,
  'Stashly could not check what is in this location.': (l) =>
      l.couldNotCheckLocationContents,
  'Stashly could not save the tag.': (l) => l.couldNotSaveTag,
  'Stashly could not load your tags.': (l) => l.couldNotLoadTagsGeneric,
  'Stashly could not load the tags.': (l) => l.couldNotLoadItemTags,
  'Stashly could not save the tags.': (l) => l.couldNotSaveTags,
  'Stashly could not remove the tag.': (l) => l.couldNotRemoveTag,
  'Stashly could not save the reminder.': (l) => l.couldNotSaveReminder,
  'Stashly could not load the reminder.': (l) => l.couldNotLoadReminderGeneric,
  'Stashly could not load your reminders.': (l) => l.couldNotLoadReminders,
  'Stashly could not remove the reminder.': (l) => l.couldNotRemoveReminder,
};
