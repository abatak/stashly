import '../../../../core/errors/failures.dart';

/// Whether the user has allowed the microphone / speech recognizer.
enum SpeechPermission { unknown, granted, denied, permanentlyDenied }

/// Dictation is for longer phrases; search is for short lookup terms.
enum SpeechListenKind { dictation, search }

/// One speech-to-text update. [isFinal] means recognition for this
/// utterance has finished; earlier updates are live partial text.
class SpeechUpdate {
  const SpeechUpdate({required this.text, required this.isFinal});

  final String text;
  final bool isFinal;
}

const microphonePermissionMessage =
    'Microphone permission is required for voice input.';

const speechUnavailableMessage =
    'Voice input isn’t available on this device. You can still type.';

const speechFailedMessage =
    'Stashly couldn’t hear that. Try again or type instead.';

/// Device speech recognition. Converts spoken words to text only;
/// it does not interpret locations, tags or item structure.
abstract interface class SpeechService {
  Future<bool> initialize();

  Future<void> startListening({
    SpeechListenKind kind = SpeechListenKind.dictation,
  });

  Future<void> stopListening();

  Future<void> cancelListening();

  Stream<SpeechUpdate> get recognizedText;

  /// Fired when the current listen session ends (stop, cancel, timeout).
  Stream<void> get sessionEnded;

  Stream<Failure> get errors;

  bool get isListening;

  bool get isAvailable;

  SpeechPermission get permission;

  Future<void> openSystemSettings();

  void dispose();
}

Failure speechFailureForError(String code) {
  switch (code) {
    case 'error_permission':
      return const PermissionFailure(microphonePermissionMessage);
    case 'error_speech_recognizer_disabled':
    case 'error_client':
    case 'error_audio_error':
      return const SpeechFailure(speechUnavailableMessage);
    case 'error_no_match':
    case 'error_speech_timeout':
    case 'error_retry':
    case 'error_network':
    case 'error_network_timeout':
    case 'error_busy':
    case 'error_server':
      return const SpeechFailure(speechFailedMessage);
    default:
      return const SpeechFailure(speechFailedMessage);
  }
}
