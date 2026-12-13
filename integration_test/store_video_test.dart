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

/// A short scripted walk through the app for the Google Play trailer.
/// Record the simulator screen while it runs:
///   xcrun simctl io DEVICE_ID recordVideo build/store_video/raw.mov
///   flutter drive --driver=test_driver/integration_test.dart \
///     --target=integration_test/store_video_test.dart -d DEVICE_ID
/// Then cut it with tool/generate_store_trailer.py.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  Future<void> wait(WidgetTester tester, [int ms = 1000]) async {
    for (var elapsed = 0; elapsed < ms; elapsed += 16) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> tapText(
    WidgetTester tester,
    String text, [
    int ms = 1000,
  ]) async {
    final target = find.text(text).first;
    await tester.ensureVisible(target);
    await wait(tester, 100);
    await tester.tap(target);
    await wait(tester, ms);
  }

  testWidgets('store video', (tester) async {
    await writeSampleData();
    app.main();
    for (
      var i = 0;
      i < 100 && find.byType(HomeScreen).evaluate().isEmpty;
      i++
    ) {
      await wait(tester, 100);
    }
    FlutterNativeSplash.remove();
    final home = tester.element(find.byType(HomeScreen));
    final router = GoRouter.of(home);
    final theme = Provider.of<ThemeSettingsProvider>(home, listen: false);
    await theme.setPreference(ThemePreference.dark);
    // Set-up ends here; the trailer starts after this still pause.
    await wait(tester, 3000);

    Future<void> type(String text, [int ms = 140]) async {
      await tester.tap(find.byType(TextField).first);
      await wait(tester, 300);
      for (var i = 1; i <= text.length; i++) {
        await tester.enterText(
          find.byType(TextField).first,
          text.substring(0, i),
        );
        await wait(tester, ms);
      }
    }

    // 1. Home.
    await wait(tester, 2000);

    // 2. The hook: "where is my passport?"
    router.go('/search');
    await wait(tester, 900);
    await type('passport');
    await wait(tester, 600);
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(tester, 2200);

    // 3. Down to a box and what is in it, then its QR label.
    router.go('/');
    await wait(tester, 1000);
    await tapText(tester, 'Garage', 900);
    await tapText(tester, 'Metal shelf', 900);
    await tapText(tester, 'Camping box', 1500);
    await tester.tap(find.byTooltip('QR label'));
    await wait(tester, 2400);
    await tester.tapAt(const Offset(20, 120));
    await wait(tester, 700);

    // 4. A lent item with its reminder.
    router.go('/');
    await wait(tester, 1000);
    await tapText(tester, 'Garage', 900);
    await tapText(tester, 'Tool wall', 900);
    await tapText(tester, 'Cordless drill', 1400);
    await tester.timedDrag(
      find.byType(Scrollable).last,
      const Offset(0, -330),
      const Duration(milliseconds: 1000),
    );
    await wait(tester, 2000);

    // 5. Stashing something new.
    router.go('/items/quick');
    await wait(tester, 1200);
    await type('Bike helmet', 110);
    await wait(tester, 1500);
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(tester, 600);

    // 6. Moving mode: tick off boxes as they are unpacked.
    router.go('/locations/moving');
    await wait(tester, 900);
    await tapText(tester, 'New flat', 1300);
    await tester.tap(find.byType(Checkbox).at(4));
    await wait(tester, 900);
    await tester.tap(find.byType(Checkbox).at(5));
    await wait(tester, 900);
    await tester.tap(find.byType(Checkbox).at(6));
    await wait(tester, 2000);

    await theme.setPreference(ThemePreference.system);
    await wait(tester, 300);
  });
}
