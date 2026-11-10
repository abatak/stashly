import 'package:flutter/material.dart';

import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/widgets/confirm_delete_dialog.dart';
import '../../domain/entities/location.dart';
import '../../domain/entities/location_contents.dart';
import '../../../../core/widgets/adaptive_dialog_action.dart';

/// Resolves to true only when the user confirms the deletion. Trashed
/// items from the location are deleted with it, and the dialog says so.
Future<bool> showDeleteLocationDialog(
  BuildContext context,
  Location location, {
  int trashedItemCount = 0,
}) {
  final l10n = context.l10n;
  return showConfirmDeleteDialog(
    context,
    title: l10n.deleteNamed(location.name),
    message: trashedItemCount == 0
        ? l10n.deleteLocationMessage
        : '${l10n.deleteLocationMessage} '
              '${l10n.deleteLocationTrashedNote(trashedItemCount)}',
  );
}

/// Explains why a location that still holds things cannot be deleted.
Future<void> showLocationNotEmptyDialog(
  BuildContext context,
  Location location,
  LocationContents contents,
) {
  final l10n = context.l10n;
  return showAdaptiveDialog<void>(
    context: context,
    builder: (context) => AlertDialog.adaptive(
      title: Text(l10n.cannotDeleteNamed(location.name)),
      content: Text(
        l10n.locationNotEmptyBody(describeLocationContents(contents, l10n)),
      ),
      actions: [
        AdaptiveDialogAction(
          isDefault: true,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.ok),
        ),
      ],
    ),
  );
}

/// For example "2 locations and 1 item".
String describeLocationContents(
  LocationContents contents,
  AppLocalizations l10n,
) {
  final parts = <String>[
    if (contents.childLocationCount > 0)
      l10n.locationCount(contents.childLocationCount),
    if (contents.itemCount > 0) l10n.itemCount(contents.itemCount),
  ];
  if (parts.length == 1) return parts.first;
  return l10n.contentsAnd(parts[0], parts[1]);
}
