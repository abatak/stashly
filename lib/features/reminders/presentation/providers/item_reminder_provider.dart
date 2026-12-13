import 'package:flutter/foundation.dart';

import '../../../../core/errors/failures.dart';
import '../../data/models/reminder.dart';
import '../../data/repositories/reminder_service.dart';
import '../../../../core/utils/load_status.dart';

/// The reminder shown on one item's details screen.
class ItemReminderProvider extends ChangeNotifier {
  ItemReminderProvider(this._service, {required this.itemId});

  final ReminderService _service;
  final String itemId;

  LoadStatus _status = LoadStatus.loading;
  String? _errorMessage;
  Reminder? _reminder;
  bool _isBusy = false;
  bool _isDisposed = false;

  LoadStatus get status => _status;
  String? get errorMessage => _errorMessage;
  Reminder? get reminder => _reminder;
  bool get isBusy => _isBusy;

  Future<void> load() async {
    if (_status != LoadStatus.ready) {
      _status = LoadStatus.loading;
      _errorMessage = null;
      _notify();
    }
    try {
      _reminder = await _service.getReminderForItem(itemId);
      _status = LoadStatus.ready;
    } on Failure catch (failure) {
      _status = LoadStatus.error;
      _errorMessage = failure.message;
    }
    _notify();
  }

  /// Adds a reminder, or changes the existing one.
  /// Returns null on success, otherwise a message to show to the user.
  Future<String?> save({required DateTime scheduledAt, String? message}) =>
      _run(() async {
        final existing = _reminder;
        _reminder = existing == null
            ? await _service.createReminder(
                itemId: itemId,
                scheduledAt: scheduledAt,
                message: message,
              )
            : await _service.updateReminder(
                existing,
                scheduledAt: scheduledAt,
                message: message,
              );
      });

  /// Returns null on success, otherwise a message to show to the user.
  Future<String?> remove() => _run(() async {
    final reminder = _reminder;
    if (reminder == null) return;
    await _service.deleteReminder(reminder);
    _reminder = null;
  });

  Future<String?> _run(Future<void> Function() action) async {
    if (_isBusy) return 'Please wait until the current change is saved.';

    _isBusy = true;
    _notify();
    try {
      await action();
      return null;
    } on Failure catch (failure) {
      return failure.message;
    } finally {
      _isBusy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
