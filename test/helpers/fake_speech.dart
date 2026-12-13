import 'dart:async';

import 'package:stashly/core/errors/failures.dart';
import 'package:stashly/features/voice/data/datasources/speech_service.dart';

/// In-memory speech recognizer for tests. Does not touch the microphone.
class FakeSpeechService implements SpeechService {
  FakeSpeechService({
    this.available = true,
    this.permission = SpeechPermission.granted,
  });

  bool available;

  @override
  SpeechPermission permission;
  Failure? startFailure;

  var initializeCalls = 0;
  var openSettingsCalls = 0;
  final List<SpeechListenKind> started = [];

  var _listening = false;
  final _recognized = StreamController<SpeechUpdate>.broadcast();
  final _sessionEnded = StreamController<void>.broadcast();
  final _errors = StreamController<Failure>.broadcast();

  @override
  Stream<SpeechUpdate> get recognizedText => _recognized.stream;

  @override
  Stream<void> get sessionEnded => _sessionEnded.stream;

  @override
  Stream<Failure> get errors => _errors.stream;

  @override
  bool get isListening => _listening;

  @override
  bool get isAvailable => available;

  @override
  Future<bool> initialize() async {
    initializeCalls++;
    return available &&
        permission != SpeechPermission.denied &&
        permission != SpeechPermission.permanentlyDenied;
  }

  @override
  Future<void> startListening({
    SpeechListenKind kind = SpeechListenKind.dictation,
  }) async {
    if (permission == SpeechPermission.denied ||
        permission == SpeechPermission.permanentlyDenied) {
      throw const PermissionFailure(microphonePermissionMessage);
    }
    if (!available) {
      throw const SpeechFailure(speechUnavailableMessage);
    }
    final failure = startFailure;
    if (failure != null) throw failure;
    if (_listening) {
      _listening = false;
      _sessionEnded.add(null);
    }
    _listening = true;
    started.add(kind);
  }

  @override
  Future<void> stopListening() async {
    _listening = false;
    _sessionEnded.add(null);
  }

  @override
  Future<void> cancelListening() async {
    _listening = false;
    _sessionEnded.add(null);
  }

  @override
  Future<void> openSystemSettings() async {
    openSettingsCalls++;
  }

  void emit(String text, {bool isFinal = false}) {
    _recognized.add(SpeechUpdate(text: text, isFinal: isFinal));
    if (isFinal) {
      _listening = false;
      _sessionEnded.add(null);
    }
  }

  void emitError(Failure failure) {
    _listening = false;
    _errors.add(failure);
  }

  @override
  void dispose() {
    _listening = false;
    unawaited(_recognized.close());
    unawaited(_sessionEnded.close());
    unawaited(_errors.close());
  }
}
