import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/errors/failures.dart';
import 'package:stashly/features/voice/data/datasources/speech_service.dart';

import '../../../helpers/fake_speech.dart';

void main() {
  late FakeSpeechService speech;

  setUp(() => speech = FakeSpeechService());
  tearDown(() => speech.dispose());

  test(
    'initialize succeeds when the recognizer and permission are available',
    () async {
      expect(await speech.initialize(), isTrue);
      expect(speech.initializeCalls, 1);
      expect(speech.isAvailable, isTrue);
    },
  );

  test('initialize fails when speech is unavailable', () async {
    speech.available = false;
    expect(await speech.initialize(), isFalse);
  });

  test('initialize fails when microphone permission is denied', () async {
    speech.permission = SpeechPermission.denied;
    expect(await speech.initialize(), isFalse);
  });

  test('startListening then stopListening emits recognized text', () async {
    final updates = <SpeechUpdate>[];
    speech.recognizedText.listen(updates.add);

    await speech.startListening();
    expect(speech.isListening, isTrue);
    expect(speech.started, [SpeechListenKind.dictation]);

    speech.emit('HDMI adapter', isFinal: true);
    await Future<void>.delayed(Duration.zero);
    expect(updates.single.text, 'HDMI adapter');
    expect(updates.single.isFinal, isTrue);

    await speech.stopListening();
    expect(speech.isListening, isFalse);
  });

  test('search listening uses the search kind', () async {
    await speech.startListening(kind: SpeechListenKind.search);
    expect(speech.started, [SpeechListenKind.search]);
  });

  test('startListening throws when the service is unavailable', () async {
    speech.available = false;
    expect(
      speech.startListening(),
      throwsA(
        isA<SpeechFailure>().having(
          (failure) => failure.message,
          'message',
          speechUnavailableMessage,
        ),
      ),
    );
  });

  test('startListening throws when permission is denied', () async {
    speech.permission = SpeechPermission.denied;
    expect(speech.startListening(), throwsA(isA<PermissionFailure>()));
  });

  test('speechFailureForError maps recognizer codes', () {
    expect(speechFailureForError('error_permission'), isA<PermissionFailure>());
    expect(
      speechFailureForError('error_speech_recognizer_disabled').message,
      speechUnavailableMessage,
    );
    expect(
      speechFailureForError('error_no_match').message,
      speechFailedMessage,
    );
  });
}
