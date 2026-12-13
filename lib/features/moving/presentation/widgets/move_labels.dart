import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../labels/data/models/location_label_code.dart';
import '../../../labels/data/datasources/label_printer.dart';
import '../../../labels/presentation/widgets/location_label_card.dart';
import '../../../labels/presentation/widgets/offscreen_label_renderer.dart';
import '../../data/models/move.dart';

/// Renders a QR label for every box and prints them, or shares them as one
/// PDF. Throws when rendering or printing fails.
Future<void> printMoveLabels(
  BuildContext context, {
  required Move move,
  required List<MoveBox> boxes,
  required bool share,
}) async {
  final printer = context.read<LabelPrinter>();
  final renderer = OffscreenLabelRenderer(context);
  final caption = context.l10n.labelCaption;
  final labels = <LabelImage>[];
  for (final box in boxes) {
    labels.add(
      await renderer.render(
        LocationLabelCard(
          code: LocationLabelCode.encode(box.id),
          name: box.name,
          path: move.name,
          caption: caption,
        ),
        title: box.name,
      ),
    );
  }
  if (share) {
    await printer.shareLabels(labels, title: move.name);
  } else {
    await printer.printLabels(labels, title: move.name);
  }
}
