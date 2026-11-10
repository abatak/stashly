import 'package:flutter/widgets.dart';
import 'package:stashly/features/labels/domain/services/label_printer.dart';
import 'package:stashly/features/labels/presentation/scanner/code_scanner.dart';

/// A camera stand-in. Tests call [scan] to "show" a QR code or [fail] to
/// simulate a denied or missing camera.
class FakeCodeScanner implements CodeScanner {
  FakeCodeScanner({this.hasTorch = true});

  ValueChanged<String>? _onCode;
  ValueChanged<ScannerFailure>? _onFailure;
  int torchToggles = 0;
  int settingsOpened = 0;

  @override
  final bool hasTorch;

  void scan(String raw) => _onCode?.call(raw);

  void fail(ScannerFailure failure) => _onFailure?.call(failure);

  @override
  Widget buildView({
    required ValueChanged<String> onCode,
    required ValueChanged<ScannerFailure> onFailure,
  }) {
    _onCode = onCode;
    _onFailure = onFailure;
    return const SizedBox.expand(key: Key('fake-camera'));
  }

  @override
  Future<void> toggleTorch() async => torchToggles++;

  @override
  Future<void> openSystemSettings() async => settingsOpened++;
}

class RecordingLabelPrinter implements LabelPrinter {
  final printed = <LabelImage>[];
  final shared = <LabelImage>[];

  @override
  Future<void> printLabel(LabelImage label) async => printed.add(label);

  @override
  Future<void> shareLabel(LabelImage label) async => shared.add(label);
}
