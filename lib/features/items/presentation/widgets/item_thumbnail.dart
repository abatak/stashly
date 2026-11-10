import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_card.dart';

/// Hero tag shared by an item's list thumbnail and its cover photo.
String itemPhotoHeroTag(String itemId) => 'item-photo-$itemId';

/// The item's cover photo at list size, or the item icon when it has none
/// (or the file can't be read).
class ItemThumbnail extends StatelessWidget {
  const ItemThumbnail({required this.itemId, this.file, super.key});

  final String itemId;
  final String? file;

  /// Matches [GlassLeadingIcon]'s footprint so rows line up.
  static const double size = 40;

  @override
  Widget build(BuildContext context) {
    final file = this.file;
    const icon = GlassLeadingIcon(Icons.inventory_2_outlined);
    if (file == null) return icon;
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return ExcludeSemantics(
      child: Hero(
        tag: itemPhotoHeroTag(itemId),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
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
