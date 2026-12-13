import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_spacing.dart';

/// A photo is always viewed full screen on black, like the system gallery.
const Color _viewerBackground = Color(0xFF000000);
const Color _onViewer = Color(0xFFFFFFFF);

/// Full-screen photos with pinch to zoom, starting at [initialFile].
Future<void> showPhotoViewer(
  BuildContext context, {
  required List<String> files,
  required String initialFile,
  required String itemName,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: context.l10n.closePhotoViewer,
    barrierColor: _viewerBackground,
    transitionDuration: AppSpacing.theme,
    pageBuilder: (context, _, _) => _PhotoViewer(
      files: files,
      initialIndex: files.indexOf(initialFile).clamp(0, files.length - 1),
      itemName: itemName,
    ),
    transitionBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

class _PhotoViewer extends StatefulWidget {
  const _PhotoViewer({
    required this.files,
    required this.initialIndex,
    required this.itemName,
  });

  final List<String> files;
  final int initialIndex;
  final String itemName;

  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  late final PageController _pages = PageController(
    initialPage: widget.initialIndex,
  );

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      color: _viewerBackground,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _pages,
            itemCount: widget.files.length,
            itemBuilder: (context, index) => InteractiveViewer(
              maxScale: 4,
              child: Image.file(
                File(widget.files[index]),
                fit: BoxFit.contain,
                semanticLabel: l10n.photoOf(widget.itemName),
                errorBuilder: (context, error, stackTrace) => Center(
                  child: Text(
                    l10n.photoCannotBeShown,
                    style: const TextStyle(color: _onViewer),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: AlignmentDirectional.topEnd,
              child: IconButton(
                tooltip: l10n.closePhotoViewer,
                color: _onViewer,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
