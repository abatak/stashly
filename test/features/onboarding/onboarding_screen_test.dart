import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:stashly/features/settings/data/models/theme_preference.dart';
import 'package:stashly/features/home/presentation/screens/home_screen.dart';
import 'package:stashly/features/onboarding/presentation/widgets/onboarding_scenes.dart';

import '../../helpers/test_app.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;

  setUp(() => appDatabase = createInMemoryAppDatabase());
  tearDown(() => appDatabase.close());

  Future<void> pumpOnboarding(
    WidgetTester tester, {
    InMemoryOnboardingRepository? onboarding,
    InMemoryThemeSettingsRepository? theme,
    Size? size,
  }) async {
    if (size != null) {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
    }
    await tester.pumpWidget(
      buildTestApp(
        appDatabase,
        onboardingRepository:
            onboarding ?? InMemoryOnboardingRepository(completed: false),
        themeSettingsRepository: theme,
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder step(int index) => find.byKey(ValueKey('onboarding-step-$index'));

  /// How much of the whole progress is filled, 0 to 1.
  double progressOf(WidgetTester tester) {
    var filled = 0.0;
    for (var index = 0; index < 3; index++) {
      filled += tester
          .widget<FractionallySizedBox>(
            find.descendant(
              of: step(index),
              matching: find.byType(FractionallySizedBox),
            ),
          )
          .widthFactor!;
    }
    return filled / 3;
  }

  testWidgets('a fresh install shows the first onboarding screen', (
    tester,
  ) async {
    await pumpOnboarding(tester);

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('Remember where everything is.'), findsOneWidget);
    expect(
      find.text(
        'Keep track of your belongings and exactly where you put them.',
      ),
      findsOneWidget,
    );
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(progressOf(tester), closeTo(1 / 3, 0.02));
    expect(find.byType(HomeScreen), findsNothing);
  });

  testWidgets('completed onboarding opens the main app', (tester) async {
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('Next walks through all three screens', (tester) async {
    await pumpOnboarding(tester);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Find it when you need it.'), findsOneWidget);
    expect(progressOf(tester), closeTo(2 / 3, 0.02));
    expect(find.text('Next'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Your things. Your space.'), findsOneWidget);
    expect(progressOf(tester), closeTo(1, 0.02));
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
  });

  testWidgets('swiping left and right changes pages and progress', (
    tester,
  ) async {
    await pumpOnboarding(tester);

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Find it when you need it.'), findsOneWidget);
    expect(progressOf(tester), closeTo(2 / 3, 0.02));

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Your things. Your space.'), findsOneWidget);
    expect(progressOf(tester), closeTo(1, 0.02));

    await tester.fling(find.byType(PageView), const Offset(400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Find it when you need it.'), findsOneWidget);
    expect(progressOf(tester), closeTo(2 / 3, 0.02));
  });

  testWidgets('progress follows the swipe before the page settles', (
    tester,
  ) async {
    await pumpOnboarding(tester);
    expect(progressOf(tester), closeTo(1 / 3, 0.02));

    await tester.drag(find.byType(PageView), const Offset(-240, 0));
    await tester.pump();

    final mid = progressOf(tester);
    expect(mid, greaterThan(1 / 3 + 0.02));
    expect(mid, lessThan(2 / 3));
  });

  testWidgets('Back appears after the first screen and goes back', (
    tester,
  ) async {
    await pumpOnboarding(tester);
    expect(find.byTooltip('Previous page'), findsNothing);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Your things. Your space.'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous page'));
    await tester.pumpAndSettle();
    expect(find.text('Find it when you need it.'), findsOneWidget);
    expect(progressOf(tester), closeTo(2 / 3, 0.02));

    await tester.tap(find.byTooltip('Previous page'));
    await tester.pumpAndSettle();
    expect(find.text('Remember where everything is.'), findsOneWidget);
    expect(find.byTooltip('Previous page'), findsNothing);
  });

  testWidgets('tapping a progress segment jumps to that screen', (
    tester,
  ) async {
    await pumpOnboarding(tester);

    await tester.tap(step(2));
    await tester.pumpAndSettle();
    expect(find.text('Your things. Your space.'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);

    await tester.tap(step(0));
    await tester.pumpAndSettle();
    expect(find.text('Remember where everything is.'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
  });

  testWidgets('screen readers hear one progress value', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpOnboarding(tester);

    expect(
      find.bySemanticsLabel('Onboarding progress, step 1 of 3'),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('Skip marks onboarding complete and opens the app', (
    tester,
  ) async {
    final onboarding = InMemoryOnboardingRepository(completed: false);
    await pumpOnboarding(tester, onboarding: onboarding);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(onboarding.completed, isTrue);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.pumpWidget(
      buildTestApp(
        appDatabase,
        onboardingRepository: onboarding,
        key: UniqueKey(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('Get Started marks onboarding complete and opens the app', (
    tester,
  ) async {
    final onboarding = InMemoryOnboardingRepository(completed: false);
    await pumpOnboarding(tester, onboarding: onboarding);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(onboarding.completed, isTrue);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.pumpWidget(
      buildTestApp(
        appDatabase,
        onboardingRepository: onboarding,
        key: UniqueKey(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsNothing);
  });

  testWidgets('the Android back button walks from screen 3 to 1', (
    tester,
  ) async {
    final onboarding = InMemoryOnboardingRepository(completed: false);
    await pumpOnboarding(tester, onboarding: onboarding);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Your things. Your space.'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Find it when you need it.'), findsOneWidget);
    expect(onboarding.completed, isFalse);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Remember where everything is.'), findsOneWidget);
    expect(onboarding.completed, isFalse);
  });

  testWidgets('back on the first screen does not complete onboarding', (
    tester,
  ) async {
    final onboarding = InMemoryOnboardingRepository(completed: false);
    await pumpOnboarding(tester, onboarding: onboarding);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(onboarding.completed, isFalse);
    expect(find.text('Remember where everything is.'), findsOneWidget);
  });

  testWidgets('onboarding fits a small phone without overflow', (tester) async {
    await pumpOnboarding(tester, size: const Size(320, 568));

    expect(tester.takeException(), isNull);
    expect(find.text('Remember where everything is.'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(step(2), findsOneWidget);
  });

  testWidgets('onboarding fits a tall phone without overflow', (tester) async {
    await pumpOnboarding(tester, size: const Size(430, 932));

    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('Your things. Your space.'), findsOneWidget);
  });

  testWidgets('illustrations keep their aspect ratio', (tester) async {
    await pumpOnboarding(tester);

    // The frame has the scene's own 4:3 shape, so the scene fills it
    // without empty bands around it.
    final frame = tester.getSize(
      find
          .ancestor(
            of: find.byType(OnboardingSceneView).first,
            matching: find.byType(ClipRRect),
          )
          .first,
    );
    expect(frame.width / frame.height, closeTo(4 / 3, 0.01));
  });

  testWidgets('dark theme still shows the tour', (tester) async {
    await pumpOnboarding(
      tester,
      theme: InMemoryThemeSettingsRepository(ThemePreference.dark),
    );
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(find.text('Remember where everything is.'), findsOneWidget);
  });

  testWidgets('light theme still shows the tour', (tester) async {
    await pumpOnboarding(
      tester,
      theme: InMemoryThemeSettingsRepository(ThemePreference.light),
    );
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.light);
    expect(find.text('Remember where everything is.'), findsOneWidget);
  });

  testWidgets('system theme still shows the tour', (tester) async {
    await pumpOnboarding(
      tester,
      theme: InMemoryThemeSettingsRepository(ThemePreference.system),
    );
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.system);
    expect(find.text('Remember where everything is.'), findsOneWidget);
  });

  testWidgets('the tour shows once on launch and again from Settings', (
    tester,
  ) async {
    final onboarding = InMemoryOnboardingRepository(completed: false);
    await tester.pumpWidget(
      buildTestApp(appDatabase, onboardingRepository: onboarding),
    );
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Skip'));
    expect(onboarding.completed, isTrue);

    // The next launch goes straight to Home.
    await tester.pumpWidget(
      buildTestApp(
        appDatabase,
        onboardingRepository: onboarding,
        key: UniqueKey(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Remember where everything is.'), findsNothing);

    // Settings opens it again; Skip returns to Settings.
    await openSettings(tester);
    await tester.scrollUntilVisible(find.text('Watch the intro again'), 200);
    await tapAndSettle(tester, find.text('Watch the intro again'));
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('Remember where everything is.'), findsOneWidget);
    await tapAndSettle(tester, find.text('Skip'));
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.text('Settings'), findsOneWidget);
    expect(onboarding.completed, isTrue);
  });

  testWidgets('a replayed tour ends with Get Started or Back on Settings', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();
    await openSettings(tester);
    Future<void> openTour() async {
      await tester.scrollUntilVisible(find.text('Watch the intro again'), 200);
      await tapAndSettle(tester, find.text('Watch the intro again'));
      expect(find.byType(OnboardingScreen), findsOneWidget);
    }

    await openTour();
    await tapAndSettle(tester, find.text('Next'));
    await tapAndSettle(tester, find.text('Next'));
    await tapAndSettle(tester, find.text('Get Started'));
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.text('Settings'), findsOneWidget);

    // System Back on the first screen closes it instead of the app.
    await openTour();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.text('Settings'), findsOneWidget);
  });
}
