import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/utils/app_accessibility.dart';

void main() {
  test('spokenPath uses commas so parent/child order is heard', () {
    expect(spokenPath(['Home', 'Office', 'Desk']), 'Home, Office, Desk');
  });

  test('itemSemanticsLabel includes location, tags and added date', () {
    expect(
      itemSemanticsLabel(
        name: 'HDMI Adapter',
        locationPath: 'Office, Desk, Drawer 2',
        tags: ['electronics'],
        addedOn: '20 Sep 2026',
      ),
      'HDMI Adapter. Location: Office, Desk, Drawer 2. '
      'Tags: electronics. Added 20 Sep 2026',
    );
  });

  testWidgets('reduced motion collapses animation durations', (tester) async {
    late Duration duration;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(
          builder: (context) {
            duration = motionAware(context, const Duration(milliseconds: 180));
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(duration, Duration.zero);
  });
}
