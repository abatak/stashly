import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/features/items/data/models/item_share_text.dart';

void main() {
  test('formats name, location and notes', () {
    expect(
      formatItemShareText(
        name: 'HDMI Adapter',
        locationPath: 'Office → Desk → Drawer 2',
        notes: 'USB-C to HDMI adapter',
      ),
      'HDMI Adapter\n'
      '\n'
      'Location:\n'
      'Office → Desk → Drawer 2\n'
      '\n'
      'Notes:\n'
      'USB-C to HDMI adapter',
    );
  });

  test('includes tags and omits blank notes', () {
    expect(
      formatItemShareText(
        name: 'HDMI Adapter',
        locationPath: 'Office',
        notes: '  ',
        tagNames: ['electronics', ' cables ', ''],
      ),
      'HDMI Adapter\n'
      '#electronics #cables\n'
      '\n'
      'Location:\n'
      'Office',
    );
  });
}
