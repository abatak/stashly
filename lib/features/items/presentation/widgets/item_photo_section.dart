import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../providers/item_details_provider.dart';

/// The item's photo with actions to add, change or remove it.
class ItemPhotoSection extends StatelessWidget {
  const ItemPhotoSection({
    required this.itemName,
    required this.enabled,
    required this.onChoosePhoto,
    required this.onRemovePhoto,
    this.locationDescription,
    super.key,
  });

  final String itemName;
  final String? locationDescription;
  final bool enabled;
  final VoidCallback onChoosePhoto;
  final VoidCallback onRemovePhoto;

  static const Key photoKey = ValueKey('item-photo');
  static const double _aspectRatio = 4 / 3;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasPhoto = context.select(
      (ItemDetailsProvider p) => p.item?.photoPath != null,
    );
    final photoFile = context.select((ItemDetailsProvider p) => p.photoFile);
    final isPhotoBusy = context.select(
      (ItemDetailsProvider p) => p.isPhotoBusy,
    );

    final Widget content;
    if (photoFile != null) {
      content = _PhotoImage(
        path: photoFile,
        itemName: itemName,
        locationDescription: locationDescription,
      );
    } else if (hasPhoto) {
      content = _PhotoPlaceholder(
        icon: Icons.image_not_supported_outlined,
        label: l10n.photoNotFound,
      );
    } else {
      content = InkWell(
        onTap: enabled ? onChoosePhoto : null,
        child: Semantics(
          button: true,
          enabled: enabled,
          label: l10n.addPhotoOf(itemName),
          excludeSemantics: true,
          child: _PhotoPlaceholder(
            icon: Icons.add_a_photo_outlined,
            label: l10n.addPhoto,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(
              maxHeight: AppSpacing.photoMaxHeight,
            ),
            child: AspectRatio(
              aspectRatio: _aspectRatio,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                child: Material(
                  color: AppColors.of(context).glassFill,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      content,
                      if (isPhotoBusy)
                        ColoredBox(
                          color: AppColors.of(context).scrim,
                          child: Center(
                            child: Semantics(
                              label: l10n.updatingPhoto,
                              child: const CircularProgressIndicator(),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (hasPhoto)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: enabled ? onChoosePhoto : null,
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: Text(l10n.changePhoto),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.of(context).error,
                      ),
                      onPressed: enabled ? onRemovePhoto : null,
                      icon: const Icon(Icons.hide_image_outlined),
                      label: Text(l10n.removePhoto),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PhotoImage extends StatelessWidget {
  const _PhotoImage({
    required this.path,
    required this.itemName,
    this.locationDescription,
  });

  final String path;
  final String itemName;
  final String? locationDescription;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      // Decodes at the displayed size instead of the stored resolution.
      builder: (context, constraints) {
        // Decode using the longer displayed side so the JPEG is not stretched
        // and is never held at camera resolution.
        final widthPx = (constraints.maxWidth * pixelRatio).round();
        final heightPx = (constraints.maxHeight * pixelRatio).round();
        final useWidth = constraints.maxWidth >= constraints.maxHeight;
        final location = locationDescription;
        return Image.file(
          File(path),
          key: ItemPhotoSection.photoKey,
          fit: BoxFit.contain,
          cacheWidth: useWidth && widthPx > 0 ? widthPx : null,
          cacheHeight: !useWidth && heightPx > 0 ? heightPx : null,
          gaplessPlayback: true,
          semanticLabel: location == null || location.isEmpty
              ? l10n.photoOf(itemName)
              : l10n.photoOfIn(itemName, location),
          errorBuilder: (context, error, stackTrace) => _PhotoPlaceholder(
            icon: Icons.broken_image_outlined,
            label: l10n.photoCannotBeShown,
          ),
        );
      },
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ExcludeSemantics(
            child: Icon(
              icon,
              size: AppSpacing.iconLg,
              color: AppColors.of(context).textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          // The photo box has a fixed aspect ratio, so long translations and
          // large text shrink into the space that is left.
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: AppColors.of(context).textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
