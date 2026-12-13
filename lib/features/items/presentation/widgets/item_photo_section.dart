import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/utils/app_accessibility.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../providers/item_gallery_provider.dart';
import 'item_thumbnail.dart';
import 'photo_viewer.dart';
import '../../../../core/widgets/accessible_progress.dart';

/// The item's photos: swipe between them, tap to view full screen, and add,
/// remove or choose the cover.
class ItemPhotoSection extends StatefulWidget {
  const ItemPhotoSection({
    required this.itemId,
    required this.itemName,
    required this.enabled,
    required this.onAddPhoto,
    required this.onRemovePhoto,
    required this.onMakeCover,
    this.locationDescription,
    super.key,
  });

  /// Marks the photo on screen, for tests.
  static const Key photoKey = ValueKey('item-photo');

  final String itemId;
  final String itemName;
  final bool enabled;
  final VoidCallback onAddPhoto;
  final ValueChanged<String> onRemovePhoto;
  final ValueChanged<String> onMakeCover;
  final String? locationDescription;

  @override
  State<ItemPhotoSection> createState() => _ItemPhotoSectionState();
}

class _ItemPhotoSectionState extends State<ItemPhotoSection> {
  static const double _aspectRatio = 4 / 3;
  final PageController _pages = PageController();

  /// The page on screen. Swiping updates only the parts that show it (the
  /// counter, dots and buttons), not the pages themselves.
  final ValueNotifier<int> _index = ValueNotifier(0);

  @override
  void dispose() {
    _pages.dispose();
    _index.dispose();
    super.dispose();
  }

  /// [_index] kept inside the list, which may have shrunk since the swipe.
  Widget _withIndex(
    int count,
    Widget Function(BuildContext context, int index) builder,
  ) {
    return ValueListenableBuilder(
      valueListenable: _index,
      builder: (context, index, _) =>
          builder(context, count == 0 ? 0 : index.clamp(0, count - 1)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final photos = context.select((ItemGalleryProvider p) => p.photos);
    final isBusy = context.select((ItemGalleryProvider p) => p.isBusy);
    final canAddMore = context.select((ItemGalleryProvider p) => p.canAddMore);
    final enabled = widget.enabled && !isBusy;

    final Widget content;
    if (photos.isEmpty) {
      content = Semantics(
        button: true,
        enabled: enabled,
        label: l10n.addPhotoOf(widget.itemName),
        excludeSemantics: true,
        child: InkWell(
          onTap: enabled ? widget.onAddPhoto : null,
          child: _PhotoPlaceholder(
            icon: Icons.add_a_photo_outlined,
            label: l10n.addPhoto,
          ),
        ),
      );
    } else {
      content = PageView.builder(
        controller: _pages,
        itemCount: photos.length,
        onPageChanged: (page) => _index.value = page,
        itemBuilder: (context, page) {
          final entry = photos[page];
          final file = entry.file;
          if (file == null) {
            return _PhotoPlaceholder(
              icon: Icons.image_not_supported_outlined,
              label: l10n.photoNotFound,
            );
          }
          final image = GestureDetector(
            onTap: () => showPhotoViewer(
              context,
              files: [for (final p in photos) ?p.file],
              initialFile: file,
              itemName: widget.itemName,
            ),
            child: _withIndex(
              photos.length,
              (context, index) => _PhotoImage(
                key: page == index ? ItemPhotoSection.photoKey : null,
                path: file,
                itemName: widget.itemName,
                locationDescription: widget.locationDescription,
              ),
            ),
          );
          // The cover flies in from the list thumbnail.
          return page == 0
              ? Hero(tag: itemPhotoHeroTag(widget.itemId), child: image)
              : image;
        },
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
                  color: colors.raised,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      content,
                      if (photos.length > 1)
                        _withIndex(
                          photos.length,
                          (context, index) => Stack(
                            fit: StackFit.expand,
                            children: [
                              PositionedDirectional(
                                top: AppSpacing.sm,
                                end: AppSpacing.sm,
                                child: _Pill(
                                  label: '${index + 1}/${photos.length}',
                                  semanticLabel: l10n.photoPosition(
                                    index + 1,
                                    photos.length,
                                  ),
                                ),
                              ),
                              if (index == 0)
                                PositionedDirectional(
                                  top: AppSpacing.sm,
                                  start: AppSpacing.sm,
                                  child: _Pill(
                                    label: l10n.coverPhoto,
                                    icon: Icons.star_rounded,
                                  ),
                                ),
                              Positioned(
                                bottom: AppSpacing.sm,
                                left: 0,
                                right: 0,
                                child: _Dots(
                                  count: photos.length,
                                  index: index,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (isBusy)
                        ColoredBox(
                          color: colors.scrim,
                          child: AccessibleProgress(label: l10n.updatingPhoto),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (photos.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: _withIndex(
                photos.length,
                (context, index) => Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    OutlinedButton.icon(
                      onPressed: enabled && canAddMore
                          ? widget.onAddPhoto
                          : null,
                      icon: const Icon(Icons.add_a_photo_outlined),
                      label: Text(l10n.addPhoto),
                    ),
                    if (index > 0)
                      OutlinedButton.icon(
                        onPressed: enabled
                            ? () {
                                widget.onMakeCover(photos[index].photo.id);
                                _pages.jumpToPage(0);
                              }
                            : null,
                        icon: const Icon(Icons.star_outline_rounded),
                        label: Text(l10n.setAsCover),
                      ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colors.error,
                      ),
                      onPressed: enabled
                          ? () => widget.onRemovePhoto(photos[index].photo.id)
                          : null,
                      icon: const Icon(Icons.hide_image_outlined),
                      label: Text(l10n.removePhoto),
                    ),
                  ],
                ),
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
    super.key,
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
        final widthPx = (constraints.maxWidth * pixelRatio).round();
        final location = locationDescription;
        return Image.file(
          File(path),
          fit: BoxFit.contain,
          cacheWidth: widthPx > 0 ? widthPx : null,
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

class _Pill extends StatelessWidget {
  const _Pill({required this.label, this.icon, this.semanticLabel});

  final String label;
  final IconData? icon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.scrim,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs / 2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: colors.onPrimary),
                const SizedBox(width: AppSpacing.xs / 2),
              ],
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: colors.onPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: motionAware(context, AppSpacing.fade),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == index ? 16 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: i == index
                    ? colors.onPrimary
                    : colors.onPrimary.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
        ],
      ),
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
