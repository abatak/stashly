import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:stashly/core/theme/app_theme.dart';
import 'package:stashly/features/voice/data/datasources/speech_service.dart';
import 'package:stashly/features/voice/presentation/widgets/voice_text_field.dart';
import 'package:stashly/core/localizations/app_localizations.dart';

import '../../../helpers/fake_speech.dart';

void main() {
  late FakeSpeechService speech;
  late TextEditingController text;

  setUp(() {
    speech = FakeSpeechService();
    text = TextEditingController();
  });

  tearDown(() {
    text.dispose();
    speech.dispose();
  });

  Future<void> pumpField(WidgetTester tester) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Provider<SpeechService>.value(
            value: speech,
            child: VoiceTextField(controller: text, labelText: 'Item name'),
          ),
        ),
      ),
    );
  }

  testWidgets('microphone is idle until tapped', (tester) async {
    await pumpField(tester);
    expect(find.byTooltip('Start voice input'), findsOneWidget);
    expect(find.byIcon(Icons.mic_none_outlined), findsOneWidget);
    expect(find.text('Listening…'), findsNothing);
  });

  testWidgets('listening shows live text in the field', (tester) async {
    await pumpField(tester);
    await tester.tap(find.byTooltip('Start voice input'));
    await tester.pump();

    expect(find.text('Listening…'), findsOneWidget);
    expect(find.byTooltip('Stop voice input'), findsWidgets);

    speech.emit('HDMI adapter in the office');
    await tester.pump();
    expect(text.text, 'HDMI adapter in the office');
    expect(find.text('HDMI adapter in the office'), findsWidgets);
  });

  testWidgets('final speech stays in the field for editing', (tester) async {
    await pumpField(tester);
    await tester.tap(find.byTooltip('Start voice input'));
    await tester.pump();
    speech.emit('HDMI adapter', isFinal: true);
    await tester.pump();

    expect(text.text, 'HDMI adapter');
    expect(find.text('Listening…'), findsNothing);

    await tester.enterText(find.byType(TextField), 'HDMI adapter drawer');
    expect(text.text, 'HDMI adapter drawer');
  });

  testWidgets('permission denied shows a friendly dialog', (tester) async {
    speech.permission = SpeechPermission.denied;
    await pumpField(tester);
    await tester.tap(find.byTooltip('Start voice input'));
    await tester.pumpAndSettle();

    expect(find.text('Microphone permission is required'), findsOneWidget);
    expect(
      find.text(
        'Voice input needs the microphone. You can keep typing instead.',
      ),
      findsOneWidget,
    );
    expect(find.text('Not now'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'typed name');
    expect(text.text, 'typed name');
  });

  testWidgets('permanently denied offers Open Settings', (tester) async {
    speech.permission = SpeechPermission.permanentlyDenied;
    await pumpField(tester);
    await tester.tap(find.byTooltip('Start voice input'));
    await tester.pumpAndSettle();

    expect(find.text('Open Settings'), findsOneWidget);
    await tester.tap(find.text('Open Settings'));
    await tester.pumpAndSettle();
    expect(speech.openSettingsCalls, 1);
  });

  testWidgets('unavailable speech shows a message and keeps typing', (
    tester,
  ) async {
    speech.available = false;
    await pumpField(tester);
    await tester.tap(find.byTooltip('Start voice input'));
    await tester.pumpAndSettle();

    expect(find.text(speechUnavailableMessage), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'still typed');
    expect(text.text, 'still typed');
  });
}
