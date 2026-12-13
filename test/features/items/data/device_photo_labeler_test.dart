import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/features/items/data/datasources/device_photo_labeler.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('keeps the three most likely things, tidied up', () {
    final names = DevicePhotoLabeler.pickSuggestions([
      {'label': 'Room', 'confidence': 0.99},
      {'label': 'musical_instrument', 'confidence': 0.7},
      {'label': 'Shoe', 'confidence': 0.95},
      {'label': 'shoe', 'confidence': 0.8},
      {'label': 'Bag', 'confidence': 0.65},
      {'label': 'Umbrella', 'confidence': 0.61},
      {'label': 42, 'confidence': 0.9},
      'not a map',
    ]);

    expect(names, ['Shoe', 'Musical instrument', 'Bag']);
  });

  test('the platform answer is used, and any failure means none', () async {
    const channel = MethodChannel('test/photo_labels');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'label');
      expect(call.arguments, {'path': '/tmp/photo.jpg'});
      return [
        {'label': 'Bicycle', 'confidence': 0.9},
      ];
    });
    final labeler = DevicePhotoLabeler(channel);
    expect(await labeler.suggestNames('/tmp/photo.jpg'), ['Bicycle']);

    messenger.setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(code: 'broken');
    });
    expect(await labeler.suggestNames('/tmp/photo.jpg'), isEmpty);

    // A platform without the channel (e.g. desktop) has no suggestions.
    messenger.setMockMethodCallHandler(channel, null);
    expect(await labeler.suggestNames('/tmp/photo.jpg'), isEmpty);
  });
}
