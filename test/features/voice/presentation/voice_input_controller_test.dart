import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/errors/failures.dart';
import 'package:stashly/features/voice/data/datasources/speech_service.dart';
import 'package:stashly/features/voice/presentation/providers/voice_input_controller.dart';

import '../../../helpers/fake_speech.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeSpeechService speech;
  late VoiceInputController controller;

  setUp(() {
    speech = FakeSpeechService();
    controller = VoiceInputController(speech, observeLifecycle: false);
  });

  tearDown(() {
    controller.dispose();
    speech.dispose();
  });

  test('start moves to listening', () async {
    await controller.start();
    expect(controller.status, VoiceInputStatus.listening);
    expect(speech.isListening, isTrue);
  });

  test('stop returns to idle', () async {
    await controller.start();
    await controller.stop();
    expect(controller.status, VoiceInputStatus.idle);
    expect(speech.isListening, isFalse);
  });

  test('recognized partial and final text are forwarded', () async {
    final changed = <String>[];
    final finals = <String>[];
    controller.dispose();
    controller = VoiceInputController(
      speech,
      observeLifecycle: false,
      onTextChanged: changed.add,
      onFinalText: finals.add,
    );

    await controller.start();
    speech.emit('HDMI');
    await Future<void>.delayed(Duration.zero);
    expect(controller.liveText, 'HDMI');
    expect(changed, ['HDMI']);

    speech.emit('HDMI adapter', isFinal: true);
    await Future<void>.delayed(Duration.zero);
    expect(finals, ['HDMI adapter']);
    expect(controller.status, VoiceInputStatus.idle);
  });

  test('unavailable service surfaces an unavailable status', () async {
    speech.available = false;
    await controller.start();
    expect(controller.status, VoiceInputStatus.unavailable);
    expect(controller.errorMessage, speechUnavailableMessage);
  });

  test('denied permission surfaces a permission status', () async {
    speech.permission = SpeechPermission.denied;
    await controller.start();
    expect(controller.status, VoiceInputStatus.permissionDenied);
    expect(controller.errorMessage, microphonePermissionMessage);
  });

  test('recognizer errors become a friendly error status', () async {
    await controller.start();
    speech.emitError(const SpeechFailure(speechFailedMessage));
    await Future<void>.delayed(Duration.zero);
    expect(controller.status, VoiceInputStatus.error);
    expect(controller.errorMessage, speechFailedMessage);
  });

  test('toggle stops an active session', () async {
    await controller.start();
    await controller.toggle();
    expect(controller.status, VoiceInputStatus.idle);
  });
}
