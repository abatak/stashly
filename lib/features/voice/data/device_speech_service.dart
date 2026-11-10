import 'dart:async';

import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../core/error/failures.dart';
import '../domain/services/speech_service.dart';

typedef OpenSettings = Future<bool> Function();

/// [SpeechToText] plus OS permission checks. Throws [Failure]s; callers
/// convert them into messages. Does not interpret what was said.
class DeviceSpeechService implements SpeechService {
  DeviceSpeechService({SpeechToText? plugin, OpenSettings? openSettings})
    : _plugin = plugin ?? SpeechToText(),
      _openSettings = openSettings ?? openAppSettings;

  final SpeechToText _plugin;
  final OpenSettings _openSettings;
  final _recognized = StreamController<SpeechUpdate>.broadcast();
  final _sessionEnded = StreamController<void>.broadcast();
  final _errors = StreamController<Failure>.broadcast();

  var _available = false;
  var _listening = false;
  var _starting = false;
  SpeechPermission _permission = SpeechPermission.unknown;

  @override
  Stream<SpeechUpdate> get recognizedText => _recognized.stream;

  @override
  Stream<void> get sessionEnded => _sessionEnded.stream;

  @override
  Stream<Failure> get errors => _errors.stream;

  @override
  bool get isListening => _listening && _plugin.isListening;

  @override
  bool get isAvailable => _available;

  @override
  SpeechPermission get permission => _permission;

  @override
  Future<bool> initialize() async {
    _permission = await _readPermission();
    if (_permission == SpeechPermission.permanentlyDenied) {
      _available = false;
      return false;
    }
    if (_available) return true;

    try {
      _available = await _plugin.initialize(
        onError: _onPluginError,
        onStatus: _onPluginStatus,
      );
    } on Object {
      _available = false;
    }
    _permission = await _readPermission();
    return _available;
  }

  @override
  Future<void> startListening({
    SpeechListenKind kind = SpeechListenKind.dictation,
  }) async {
    final available = await initialize();
    _permission = await _readPermission();
    if (_permission == SpeechPermission.permanentlyDenied ||
        _permission == SpeechPermission.denied) {
      throw const PermissionFailure(microphonePermissionMessage);
    }
    if (!available) {
      throw const SpeechFailure(speechUnavailableMessage);
    }

    _starting = true;
    try {
      if (_plugin.isListening) {
        await _plugin.cancel();
        _listening = false;
        _emitSessionEnded();
      }
      await _plugin.listen(
        onResult: (result) {
          if (_recognized.isClosed) return;
          _recognized.add(
            SpeechUpdate(
              text: result.recognizedWords,
              isFinal: result.finalResult,
            ),
          );
        },
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
          listenMode: kind == SpeechListenKind.search
              ? ListenMode.search
              : ListenMode.dictation,
          pauseFor: const Duration(seconds: 3),
          listenFor: const Duration(seconds: 30),
        ),
      );
      _listening = true;
    } on Object {
      _listening = false;
      throw const SpeechFailure(speechUnavailableMessage);
    } finally {
      _starting = false;
    }
  }

  @override
  Future<void> stopListening() async {
    _listening = false;
    try {
      await _plugin.stop();
    } on Object {
      _emitSessionEnded();
    }
  }

  @override
  Future<void> cancelListening() async {
    _listening = false;
    try {
      await _plugin.cancel();
    } on Object {
      _emitSessionEnded();
    }
  }

  @override
  Future<void> openSystemSettings() async {
    await _openSettings();
  }

  @override
  void dispose() {
    _listening = false;
    unawaited(_plugin.cancel());
    unawaited(_recognized.close());
    unawaited(_sessionEnded.close());
    unawaited(_errors.close());
  }

  void _onPluginError(SpeechRecognitionError error) {
    _listening = false;
    if (_errors.isClosed) return;
    _errors.add(speechFailureForError(error.errorMsg));
  }

  void _onPluginStatus(String status) {
    if (status == SpeechToText.listeningStatus) {
      _listening = true;
      return;
    }
    if (status == SpeechToText.doneStatus ||
        status == SpeechToText.notListeningStatus) {
      _listening = false;
      if (!_starting) _emitSessionEnded();
    }
  }

  void _emitSessionEnded() {
    if (!_sessionEnded.isClosed) _sessionEnded.add(null);
  }

  Future<SpeechPermission> _readPermission() async {
    try {
      final mic = await Permission.microphone.status;
      if (mic.isPermanentlyDenied || mic.isRestricted) {
        return SpeechPermission.permanentlyDenied;
      }
      if (mic.isGranted) return SpeechPermission.granted;
      if (mic.isDenied) return SpeechPermission.denied;
    } on Object {
      // permission_handler may be unavailable; fall through.
    }
    if (await _plugin.hasPermission) return SpeechPermission.granted;
    return SpeechPermission.denied;
  }
}
