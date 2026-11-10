import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import 'code_scanner.dart';

/// [CodeScanner] backed by the device camera (ML Kit on Android, Vision on
/// iOS). Only QR codes are detected.
class CameraCodeScanner implements CodeScanner {
  MobileScannerController? _controller;

  @override
  bool get hasTorch => true;

  @override
  Widget buildView({
    required ValueChanged<String> onCode,
    required ValueChanged<ScannerFailure> onFailure,
  }) {
    return _CameraView(
      onCreated: (controller) => _controller = controller,
      onCode: onCode,
      onFailure: onFailure,
    );
  }

  @override
  Future<void> toggleTorch() async {
    await _controller?.toggleTorch();
  }

  @override
  Future<void> openSystemSettings() async {
    await openAppSettings();
  }
}

class _CameraView extends StatefulWidget {
  const _CameraView({
    required this.onCreated,
    required this.onCode,
    required this.onFailure,
  });

  final ValueChanged<MobileScannerController?> onCreated;
  final ValueChanged<String> onCode;
  final ValueChanged<ScannerFailure> onFailure;

  @override
  State<_CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<_CameraView> {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  @override
  void initState() {
    super.initState();
    widget.onCreated(_controller);
  }

  @override
  void dispose() {
    widget.onCreated(null);
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw != null && raw.isNotEmpty) {
        widget.onCode(raw);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MobileScanner(
      controller: _controller,
      onDetect: _onDetect,
      errorBuilder: (context, error) {
        final failure =
            error.errorCode == MobileScannerErrorCode.permissionDenied
            ? ScannerFailure.permissionDenied
            : ScannerFailure.unavailable;
        // Report after this frame; the page swaps in its own message.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onFailure(failure);
        });
        return const SizedBox.expand();
      },
    );
  }
}
