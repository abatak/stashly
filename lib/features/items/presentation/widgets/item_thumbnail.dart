import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/icon_tile.dart';

/// Hero tag shared by an item's list thumbnail and its cover photo.
String itemPhotoHeroTag(String itemId) => 'item-photo-$itemId';

/// The item's cover photo at list size, or the item icon when it has none
/// (or the file can't be read).
class ItemThumbnail extends StatelessWidget {
  const ItemThumbnail({
    required this.itemId,
    this.file,
    this.size = AppSpacing.iconTile,
    super.key,
  });

  final String itemId;
  final String? file;

  /// Matches [IconTile]'s footprint so rows line up.
  final double size;

  @override
  Widget build(BuildContext context) {
    final file = this.file;
    final icon = IconTile(
      Icons.inventory_2_outlined,
      tone: AppTone.neutral,
      size: size,
    );
    if (file == null) return icon;
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return ExcludeSemantics(
      child: Hero(
        tag: itemPhotoHeroTag(itemId),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.3),
          child: Image.file(
            File(file),
            width: size,
            height: size,
            fit: BoxFit.cover,
            cacheWidth: pixels,
            gaplessPlayback: true,
            errorBuilder: (context, error, stackTrace) => icon,
          ),
        ),
      ),
    );
  }
}
