import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/app/splash/splash_overlay.dart';
import 'package:stashly/core/theme/app_theme.dart';
import 'package:stashly/core/localizations/app_localizations.dart';

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  @override
  Widget build(BuildContext context) => const Text('App home');
}

void main() {
  late ValueNotifier<bool> start;

  setUp(() => start = ValueNotifier(false));
  tearDown(() => start.dispose());

  Future<void> pumpSplash(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    bool reduceMotion = false,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: reduceMotion,
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: SplashOverlay(start: start, child: const _Counter()),
      ),
    );
    await tester.pump();
  }

  Finder logo(String asset) => find.byWidgetPredicate(
    (widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName == asset,
  );

  double opacityAbove(WidgetTester tester, Finder finder) => tester
      .widget<Opacity>(
        find.ancestor(of: finder, matching: find.byType(Opacity)).first,
      )
      .opacity;

  testWidgets('holds the launch image until started, then plays and '
      'gets out of the way', (tester) async {
    await pumpSplash(tester);
    final home = tester.state(find.byType(_Counter));

    // Same picture as the native launch screen, words not shown yet.
    expect(logo('assets/splash/splash_logo.png'), findsOneWidget);
    expect(opacityAbove(tester, find.text('STASH IT ANYWHERE')), 0);
    await tester.pump(const Duration(seconds: 3));
    expect(logo('assets/splash/splash_logo.png'), findsOneWidget);

    start.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1450));
    expect(find.text('Stashly'), findsOneWidget);
    expect(opacityAbove(tester, find.text('FIND IT IN SECONDS')), 1);
    // Styled like the rest of the app, not as unstyled debug text.
    final style = DefaultTextStyle.of(tester.element(find.text('Stashly')))
        .style;
    expect(style.decoration, isNot(TextDecoration.underline));

    await tester.pumpAndSettle();
    expect(find.text('Stashly'), findsNothing);
    expect(find.byType(Image), findsNothing);
    // The app underneath was built all along and kept its state.
    expect(tester.state(find.byType(_Counter)), same(home));
  });

  testWidgets('follows the phone in dark mode, as the launch screen does', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await pumpSplash(tester);

    expect(logo('assets/splash/splash_logo_dark.png'), findsOneWidget);
  });

  testWidgets('the tagline is translated', (tester) async {
    await pumpSplash(tester, locale: const Locale('hr'));

    expect(find.text('SPREMI BILO GDJE'), findsOneWidget);
    expect(find.text('PRONAĐI U SEKUNDI'), findsOneWidget);
  });

  testWidgets('with reduced motion it shows briefly without moving', (
    tester,
  ) async {
    await pumpSplash(tester, reduceMotion: true);

    start.value = true;
    await tester.pump();
    // Everything is in place at once.
    expect(opacityAbove(tester, find.text('FIND IT IN SECONDS')), 1);

    await tester.pumpAndSettle();
    expect(find.text('Stashly'), findsNothing);
    expect(find.text('App home'), findsOneWidget);
  });

  for (final locale in const ['fr', 'de', 'ru']) {
    testWidgets('fits a small phone with large text in $locale', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await pumpSplash(tester, locale: Locale(locale), textScale: 2);
      start.value = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1400));

      expect(tester.takeException(), isNull);
    });
  }
}
