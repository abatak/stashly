import 'package:flutter/foundation.dart';

import '../../../../core/errors/failures.dart';
import '../../../locations/data/repositories/location_repository.dart';
import '../../data/models/location_label_code.dart';
import '../scanner/code_scanner.dart';

enum ScanStatus {
  scanning,
  checking,
  found,
  notStashlyCode,
  locationMissing,
  error,
  permissionDenied,
  cameraUnavailable,
}

/// Turns scanned QR text into a location to open.
///
/// The camera reports the same code many times per second, so a code is
/// handled once: repeats are ignored while it is being checked, after it
/// was found, and while its "not a Stashly code" message is showing.
class ScanProvider extends ChangeNotifier {
  ScanProvider(this._locations);

  final LocationRepository _locations;

  ScanStatus _status = ScanStatus.scanning;
  String? _foundLocationId;
  String? _lastRejected;
  bool _disposed = false;

  ScanStatus get status => _status;

  /// Set once [status] is [ScanStatus.found].
  String? get foundLocationId => _foundLocationId;

  bool get canScan =>
      _status == ScanStatus.scanning ||
      _status == ScanStatus.notStashlyCode ||
      _status == ScanStatus.locationMissing;

  Future<void> handleCode(String raw) async {
    if (!canScan || raw == _lastRejected) return;

    final locationId = LocationLabelCode.parse(raw);
    if (locationId == null) {
      _lastRejected = raw;
      _set(ScanStatus.notStashlyCode);
      return;
    }

    _set(ScanStatus.checking);
    try {
      final location = await _locations.getLocationById(locationId);
      if (location == null) {
        _lastRejected = raw;
        _set(ScanStatus.locationMissing);
        return;
      }
      _foundLocationId = location.id;
      _set(ScanStatus.found);
    } on Failure {
      _set(ScanStatus.error);
    }
  }

  void reportFailure(ScannerFailure failure) {
    _set(switch (failure) {
      ScannerFailure.permissionDenied => ScanStatus.permissionDenied,
      ScannerFailure.unavailable => ScanStatus.cameraUnavailable,
    });
  }

  /// Back to scanning, for example after an error or when returning to
  /// the scanner. A code rejected earlier can be tried again.
  void resume() {
    _lastRejected = null;
    _foundLocationId = null;
    _set(ScanStatus.scanning);
  }

  void _set(ScanStatus status) {
    if (_disposed) return;
    _status = status;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
