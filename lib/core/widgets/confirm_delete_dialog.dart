import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../extensions/app_l10n.dart';
import 'adaptive_dialog_action.dart';

/// Asks the user to confirm a destructive action.
/// Resolves to true only when the user taps the confirm button.
Future<bool> showConfirmDeleteDialog(
  BuildContext context, {
  required String title,
  required String message,
  String? confirmLabel,
}) async {
  final l10n = context.l10n;
  final confirmed = await showAdaptiveDialog<bool>(
    context: context,
    builder: (context) => AlertDialog.adaptive(
      semanticLabel: title,
      title: Text(title),
      content: Text(message),
      actions: [
        AdaptiveDialogAction(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        AdaptiveDialogAction(
          isDestructive: true,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel ?? l10n.delete),
        ),
      ],
    ),
  );
  if (confirmed ?? false) unawaited(HapticFeedback.mediumImpact());
  return confirmed ?? false;
}
