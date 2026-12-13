part of 'item_details_screen.dart';

// What the buttons on the item details page do.

Future<void> _shareItem(BuildContext context) async {
  final details = context.read<ItemDetailsProvider>();
  final item = details.item;
  if (item == null) return;
  final tags = context.read<ItemTagsProvider>().tags;
  final l10n = context.l10n;
  final text = formatItemShareText(
    name: item.name,
    locationPath: formatLocationPath(details.locationPath),
    notes: item.notes,
    tagNames: tags.map((tag) => tag.name),
    locationLabel: l10n.shareLocationLabel,
    notesLabel: l10n.shareNotesLabel,
  );
  try {
    await context.read<ItemShare>().share(text);
  } on Object {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showMessage(l10n.couldNotShareItem);
    }
  }
}

Future<void> _editItem(BuildContext context) async {
  final provider = context.read<ItemDetailsProvider>();
  final saved = await context.push<bool>(
    AppRoutes.editItemPath(provider.itemId),
  );
  if (!(saved ?? false) || !context.mounted) return;
  final status = context.read<ItemStatusProvider>();
  await provider.load();
  await status.reload();
}

Future<void> _moveItem(BuildContext context) async {
  final provider = context.read<ItemDetailsProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;

  final status = context.read<ItemStatusProvider>();
  final path = await showLocationPicker(
    context,
    initialLocationId: provider.item?.locationId,
  );
  if (path == null || path.last.id == provider.item?.locationId) return;

  final error = await provider.moveTo(path);
  if (error == null) await status.reload();
  messenger.showMessage(
    error != null
        ? localizeMessage(l10n, error)
        : l10n.movedToNamed(path.last.name),
  );
}

Future<void> _addPhoto(BuildContext context) async {
  final gallery = context.read<ItemGalleryProvider>();
  final details = context.read<ItemDetailsProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;

  final source = await showPhotoSourceSheet(context, title: l10n.addPhoto);
  if (source == null) return;

  final error = await gallery.add(source);
  if (error != null) {
    messenger.showMessage(localizeMessage(l10n, error));
    return;
  }
  // The cover may have changed, which the share text and lists use.
  await details.load();
}

Future<void> _removePhoto(BuildContext context, String photoId) async {
  final gallery = context.read<ItemGalleryProvider>();
  final details = context.read<ItemDetailsProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;

  final confirmed = await showConfirmDeleteDialog(
    context,
    title: l10n.removePhotoTitle,
    message: l10n.removePhotoMessage,
    confirmLabel: l10n.remove,
  );
  if (!confirmed) return;

  final error = await gallery.remove(photoId);
  messenger.showMessage(
    error != null ? localizeMessage(l10n, error) : l10n.photoRemoved,
  );
  if (error == null) await details.load();
}

Future<void> _makeCover(BuildContext context, String photoId) async {
  final gallery = context.read<ItemGalleryProvider>();
  final details = context.read<ItemDetailsProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;

  final error = await gallery.makeCover(photoId);
  messenger.showMessage(
    error != null ? localizeMessage(l10n, error) : l10n.coverChanged,
  );
  if (error == null) await details.load();
}

Future<void> _deleteItem(BuildContext context) async {
  final provider = context.read<ItemDetailsProvider>();
  final messenger = ScaffoldMessenger.of(context);
  // The page closes after deleting, so Undo talks to the repository and
  // service directly instead of this page's provider.
  final items = context.read<ItemRepository>();
  final reminders = context.read<ReminderService>();
  final changes = context.read<DataChanges>();
  final item = provider.item;
  if (item == null) return;

  final l10n = context.l10n;
  final confirmed = await showConfirmDeleteDialog(
    context,
    title: l10n.deleteNamed(item.name),
    message: l10n.deleteItemMessage,
  );
  if (!confirmed) return;

  final error = await provider.delete();
  if (error != null) {
    messenger.showMessage(localizeMessage(l10n, error));
    return;
  }
  messenger.showUndoMessage(
    l10n.movedToTrashNamed(item.name),
    undoLabel: l10n.undo,
    onUndo: () => restoreFromTrash(
      items: items,
      reminders: reminders,
      changes: changes,
      messenger: messenger,
      itemId: item.id,
      successMessage: l10n.restoredNamed(item.name),
      localize: (message) => localizeMessage(l10n, message),
    ),
  );
  if (context.mounted) context.pop(true);
}
