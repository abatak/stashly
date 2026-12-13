import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../data/datasources/label_printer.dart';
import 'location_label_card.dart';

/// Renders label cards to PNG without showing them, for printing many
/// labels at once. Each label is laid out in its own small render tree that
/// carries the app's theme from [context].
class OffscreenLabelRenderer {
  OffscreenLabelRenderer(this.context);

  final BuildContext context;

  /// Same resolution as the single-label sheet.
  static const double pixelRatio = 4;

  Future<LabelImage> render(
    LocationLabelCard card, {
    required String title,
  }) async {
    final boundary = RenderRepaintBoundary();
    final view = View.of(context);
    final renderView = RenderView(
      view: view,
      configuration: ViewConfiguration(
        logicalConstraints: BoxConstraints.loose(
          const Size(LocationLabelCard.width, 1000),
        ),
        devicePixelRatio: pixelRatio,
      ),
      child: RenderPositionedBox(alignment: Alignment.topLeft, child: boundary),
    );
    final pipelineOwner = PipelineOwner()..rootNode = renderView;
    renderView.prepareInitialFrame();
    final focusManager = FocusManager();
    final buildOwner = BuildOwner(focusManager: focusManager);

    // Theme and text direction come from the app; the card itself turns off
    // text scaling, as a print has a fixed size.
    final child = InheritedTheme.captureAll(
      context,
      MediaQuery(
        data: MediaQuery.of(context),
        child: Directionality(
          textDirection: Directionality.of(context),
          child: card,
        ),
      ),
    );
    final root = RenderObjectToWidgetAdapter<RenderBox>(
      container: boundary,
      child: child,
    ).attachToRenderTree(buildOwner);
    try {
      buildOwner
        ..buildScope(root)
        ..finalizeTree();
      pipelineOwner
        ..flushLayout()
        ..flushCompositingBits()
        ..flushPaint();
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        return LabelImage(
          pngBytes: data!.buffer.asUint8List(),
          title: title,
          widthMillimeters: LocationLabelCard.printWidthMillimeters,
        );
      } finally {
        image.dispose();
      }
    } finally {
      // Unmount the tree so nothing it built stays alive.
      RenderObjectToWidgetAdapter<RenderBox>(container: boundary)
          .attachToRenderTree(buildOwner, root);
      buildOwner.finalizeTree();
      focusManager.dispose();
    }
  }
}
