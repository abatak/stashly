import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/theme/app_theme.dart';
import 'package:stashly/features/labels/data/models/location_label_code.dart';
import 'package:stashly/features/labels/presentation/widgets/location_label_card.dart';
import 'package:stashly/features/labels/presentation/widgets/offscreen_label_renderer.dart';

void main() {
  testWidgets('renders a label that is never shown, at print size', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );

    final label = (await tester.runAsync(
      () => OffscreenLabelRenderer(context).render(
        LocationLabelCard(
          code: LocationLabelCode.encode(
            '6f1c2a3b-4d5e-4f60-8a7b-9c0d1e2f3a4b',
          ),
          name: 'Box 7',
          path: 'Move to Zagreb',
          caption: 'Scan with Stashly',
        ),
        title: 'Box 7',
      ),
    ))!;

    expect(label.title, 'Box 7');
    expect(label.widthMillimeters, LocationLabelCard.printWidthMillimeters);
    final image = (await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(label.pngBytes);
      return (await codec.getNextFrame()).image;
    }))!;
    addTearDown(image.dispose);
    // The card's logical width at the print pixel ratio.
    expect(
      image.width,
      (LocationLabelCard.width * OffscreenLabelRenderer.pixelRatio).round(),
    );
    expect(image.height, greaterThan(100));
    // Nothing was added to the visible screen.
    expect(find.text('Box 7'), findsNothing);
  });
}
