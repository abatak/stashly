import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:stashly/features/items/data/datasources/device_photo_labeler.dart';

/// Checks the native photo labeler answers on a real device or simulator.
/// Run with: flutter test integration_test/photo_labels_test.dart -d DEVICE
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the device labels a photo without failing', (tester) async {
    final bytes = await rootBundle.load('assets/icon/stashly_icon.png');
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/label_check.png');
    await file.writeAsBytes(bytes.buffer.asUint8List());

    const channel = MethodChannel('stashly/photo_labels');
    final raw = await channel.invokeListMethod<Object?>('label', {
      'path': file.path,
    });
    // ignore: avoid_print
    print('Raw labels: $raw');
    expect(raw, isA<List<Object?>>());
    final names = await DevicePhotoLabeler().suggestNames(file.path);
    // ignore: avoid_print
    print('Suggestions: $names');
    expect(names.length, lessThanOrEqualTo(3));
  });
}
