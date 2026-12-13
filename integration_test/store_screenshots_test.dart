import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';
import 'package:stashly/features/home/presentation/screens/home_screen.dart';
import 'package:stashly/features/settings/data/models/theme_preference.dart';
import 'package:stashly/features/settings/presentation/providers/theme_settings_provider.dart';
import 'package:stashly/main.dart' as app;

import 'sample_data.dart';

/// Takes the Google Play screenshots from the real app.
///
/// Writes sample data into a fresh install first. Run with:
///   flutter drive --driver=test_driver/integration_test.dart \
///     --target=integration_test/store_screenshots_test.dart -d DEVICE_ID
/// Screenshots land in build/store_screens/.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  /// Pumps frames for [time]; pumpAndSettle would wait forever on
  /// repeating animations such as progress indicators.
  Future<void> wait(WidgetTester tester, [int ms = 1200]) async {
    for (var elapsed = 0; elapsed < ms; elapsed += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).first);
    await tester.pump();
    await tester.tap(find.text(text).first);
    await wait(tester);
  }

  Future<void> shot(String name) => binding.takeScreenshot(name);

  testWidgets('store screenshots', (tester) async {
    await writeSampleData();
    app.main();
    // Splash animation and first load.
    for (
      var i = 0;
      i < 100 && find.byType(HomeScreen).evaluate().isEmpty;
      i++
    ) {
      await wait(tester, 100);
    }
    // Under the test binding the native launch view may stay on top.
    FlutterNativeSplash.remove();
    await wait(tester, 2500);
    await shot('home_light');

    final home = tester.element(find.byType(HomeScreen));
    final router = GoRouter.of(home);

    // The store design is dark, so every other screen is shown dark.
    await Provider.of<ThemeSettingsProvider>(
      home,
      listen: false,
    ).setPreference(ThemePreference.dark);
    await wait(tester, 1500);
    await shot('home');

    // An item that is lent out, with its reminder and history. Scrolled
    // a little, past the empty photo area.
    await tapText(tester, 'Garage');
    await tapText(tester, 'Tool wall');
    await tapText(tester, 'Cordless drill');
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -245));
    await wait(tester, 800);
    await shot('item');

    // A box and what is in it, then its QR label.
    router.go('/');
    await wait(tester);
    await tapText(tester, 'Garage');
    await tapText(tester, 'Metal shelf');
    await tapText(tester, 'Camping box');
    await shot('place');
    await tester.tap(find.byTooltip('QR label'));
    await wait(tester, 1500);
    await shot('label');
    await tester.tapAt(const Offset(20, 120));
    await wait(tester);

    // Moving mode, halfway through unpacking.
    router.go('/locations/moving');
    await wait(tester, 1500);
    await tapText(tester, 'New flat');
    await wait(tester, 1500);
    await shot('move');

    // Search.
    router.go('/search');
    await wait(tester);
    await tester.enterText(find.byType(TextField).first, 'camping');
    await wait(tester, 1500);
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(tester, 800);
    await shot('search');

    // Back to following the phone, as a fresh install does.
    await Provider.of<ThemeSettingsProvider>(
      home,
      listen: false,
    ).setPreference(ThemePreference.system);
    await wait(tester);
  });
}
