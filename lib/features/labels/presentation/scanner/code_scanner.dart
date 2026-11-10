import 'package:flutter/widgets.dart';

/// Why the camera cannot scan.
enum ScannerFailure { permissionDenied, unavailable }

/// Live camera view that reports QR codes it reads.
///
/// The real implementation uses the device camera; tests supply a fake so
/// the scan flow runs without hardware.
abstract interface class CodeScanner {
  /// A full-size camera preview. [onCode] is called with the raw text of
  /// each QR code seen, [onFailure] when the camera cannot be used.
  Widget buildView({
    required ValueChanged<String> onCode,
    required ValueChanged<ScannerFailure> onFailure,
  });

  /// Whether this scanner has a flashlight that [toggleTorch] can switch.
  bool get hasTorch;

  Future<void> toggleTorch();

  /// Opens the app's page in system settings so camera access can be
  /// granted after it was denied.
  Future<void> openSystemSettings();
}
