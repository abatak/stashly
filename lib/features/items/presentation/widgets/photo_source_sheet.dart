import 'package:flutter/material.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../data/datasources/photo_picker.dart';

/// Asks whether to take a new photo or choose one from the gallery.
/// Resolves to null when the sheet is dismissed.
Future<PhotoSource?> showPhotoSourceSheet(
  BuildContext context, {
  required String title,
}) {
  return showModalBottomSheet<PhotoSource>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      final l10n = context.l10n;
      return SafeArea(
        child: Semantics(
          namesRoute: true,
          label: title,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                ListTile(
                  leading: const ExcludeSemantics(
                    child: Icon(Icons.photo_camera_outlined),
                  ),
                  title: Text(l10n.takePhoto),
                  onTap: () => Navigator.of(context).pop(PhotoSource.camera),
                ),
                ListTile(
                  leading: const ExcludeSemantics(
                    child: Icon(Icons.photo_library_outlined),
                  ),
                  title: Text(l10n.chooseFromGallery),
                  onTap: () => Navigator.of(context).pop(PhotoSource.gallery),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
