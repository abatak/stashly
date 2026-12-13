import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../../core/errors/failures.dart';
import '../../data/datasources/speech_service.dart';

enum VoiceInputStatus {
  idle,
  listening,
  processing,
  error,
  unavailable,
  permissionDenied,
}

/// Owns one speech session and maps it onto a text field.
///
/// Speech is only turned into text; this class does not guess locations,
/// tags or item structure.
class VoiceInputController extends ChangeNotifier with WidgetsBindingObserver {
  VoiceInputController(
    this._speech, {
    this.kind = SpeechListenKind.dictation,
    this.onTextChanged,
    this.onFinalText,
    this.observeLifecycle = true,
  }) {
    _textSub = _speech.recognizedText.listen(_onUpdate);
    _errorSub = _speech.errors.listen(_onError);
    _sessionSub = _speech.sessionEnded.listen((_) => _onSessionEnded());
    if (observeLifecycle) {
      WidgetsBinding.instance.addObserver(this);
    }
  }

  final SpeechService _speech;
  final SpeechListenKind kind;
  final ValueChanged<String>? onTextChanged;
  final ValueChanged<String>? onFinalText;
  final bool observeLifecycle;

  VoiceInputStatus _status = VoiceInputStatus.idle;
  String _liveText = '';
  String? _errorMessage;
  var _emittedFinal = false;
  var _ignoreSessionEnd = false;
  var _disposed = false;
  late final StreamSubscription<SpeechUpdate> _textSub;
  late final StreamSubscription<Failure> _errorSub;
  late final StreamSubscription<void> _sessionSub;

  VoiceInputStatus get status => _status;
  String get liveText => _liveText;
  String? get errorMessage => _errorMessage;
  bool get isListening => _status == VoiceInputStatus.listening;
  bool get needsSettings =>
      _speech.permission == SpeechPermission.permanentlyDenied;

  Future<void> openSettings() => _speech.openSystemSettings();

  Future<void> toggle() async {
    if (_status == VoiceInputStatus.listening ||
        _status == VoiceInputStatus.processing) {
      await stop();
      return;
    }
    await start();
  }

  Future<void> start() async {
    if (_disposed) return;
    _errorMessage = null;
    _liveText = '';
    _emittedFinal = false;
    _status = VoiceInputStatus.processing;
    _notify();

    _ignoreSessionEnd = true;
    try {
      await _speech.startListening(kind: kind);
      if (_disposed) {
        await _speech.cancelListening();
        return;
      }
      _status = VoiceInputStatus.listening;
    } on PermissionFailure catch (failure) {
      _status = VoiceInputStatus.permissionDenied;
      _errorMessage = failure.message;
    } on SpeechFailure catch (failure) {
      _status = failure.message == speechUnavailableMessage
          ? VoiceInputStatus.unavailable
          : VoiceInputStatus.error;
      _errorMessage = failure.message;
    } on Failure catch (failure) {
      _status = VoiceInputStatus.error;
      _errorMessage = failure.message;
    } finally {
      _ignoreSessionEnd = false;
    }
    _notify();
  }

  Future<void> stop() async {
    if (_disposed) return;
    if (_status == VoiceInputStatus.listening) {
      _status = VoiceInputStatus.processing;
      _notify();
    }
    try {
      await _speech.stopListening();
    } on Failure {
      // Stopping is best-effort; the field still holds whatever was heard.
    }
    _finishIdle(keepLive: true);
  }

  void _onUpdate(SpeechUpdate update) {
    if (_disposed) return;
    if (_status != VoiceInputStatus.listening &&
        _status != VoiceInputStatus.processing) {
      return;
    }
    _liveText = update.text;
    if (update.text.isNotEmpty) onTextChanged?.call(update.text);
    if (update.isFinal) {
      _emitFinal(update.text);
      _finishIdle(keepLive: true);
      return;
    }
    _notify();
  }

  void _onError(Failure failure) {
    if (_disposed) return;
    if (_status != VoiceInputStatus.listening &&
        _status != VoiceInputStatus.processing) {
      return;
    }
    if (failure is PermissionFailure) {
      _status = VoiceInputStatus.permissionDenied;
    } else if (failure.message == speechUnavailableMessage) {
      _status = VoiceInputStatus.unavailable;
    } else {
      _status = VoiceInputStatus.error;
    }
    _errorMessage = failure.message;
    _notify();
  }

  void _onSessionEnded() {
    if (_disposed || _ignoreSessionEnd) return;
    if (_status != VoiceInputStatus.listening &&
        _status != VoiceInputStatus.processing) {
      return;
    }
    _emitFinal(_liveText);
    _finishIdle(keepLive: true);
  }

  void _emitFinal(String text) {
    if (_emittedFinal) return;
    _emittedFinal = true;
    final trimmed = text.trim();
    if (trimmed.isNotEmpty) onFinalText?.call(trimmed);
  }

  void _finishIdle({bool keepLive = false}) {
    if (!keepLive) _liveText = '';
    if (_status != VoiceInputStatus.permissionDenied &&
        _status != VoiceInputStatus.unavailable &&
        _status != VoiceInputStatus.error) {
      _status = VoiceInputStatus.idle;
    }
    _notify();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      unawaited(stop());
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (observeLifecycle) {
      WidgetsBinding.instance.removeObserver(this);
    }
    unawaited(_textSub.cancel());
    unawaited(_errorSub.cancel());
    unawaited(_sessionSub.cancel());
    if (_status == VoiceInputStatus.listening ||
        _status == VoiceInputStatus.processing) {
      unawaited(_speech.cancelListening());
    }
    super.dispose();
  }
}
