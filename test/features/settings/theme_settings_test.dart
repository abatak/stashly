import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/features/settings/data/theme_settings_repository_impl.dart';
import 'package:stashly/features/settings/domain/theme_preference.dart';
import 'package:stashly/features/settings/presentation/providers/theme_settings_provider.dart';
import 'package:stashly/core/database/app_database.dart';

import '../../helpers/test_app.dart';
import '../../helpers/test_database.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('stashly_theme_');
  });

  tearDown(() => tempDir.delete(recursive: true));

  ThemeSettingsRepositoryImpl repository() =>
      ThemeSettingsRepositoryImpl(documentsDirectory: () async => tempDir);

  test('defaults to the system appearance', () async {
    expect(await repository().load(), ThemePreference.system);
  });

  test('remembers the chosen appearance', () async {
    final first = repository();
    await first.save(ThemePreference.dark);
    expect(await repository().load(), ThemePreference.dark);

    await first.save(ThemePreference.light);
    expect(await repository().load(), ThemePreference.light);
  });

  test('the provider exposes ThemeMode and keeps the last choice', () async {
    final provider = ThemeSettingsProvider(repository());
    addTearDown(provider.dispose);

    await provider.load();
    expect(provider.themeMode, ThemeMode.system);

    await provider.setPreference(ThemePreference.dark);
    expect(provider.preference, ThemePreference.dark);
    expect(provider.themeMode, ThemeMode.dark);
    expect(await repository().load(), ThemePreference.dark);
  });

  group('settings screen', () {
    late AppDatabase appDatabase;

    setUp(() => appDatabase = createInMemoryAppDatabase());
    tearDown(() => appDatabase.close());

    testWidgets('choosing Dark in Settings applies the dark theme', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(appDatabase));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Open Settings'));
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);
    });

    // The reveal paints a snapshot of the old screen over the new theme.
    final revealOverlay = find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint &&
          widget.painter.runtimeType.toString() == '_RevealPainter',
    );

    testWidgets('switching light to dark plays a circular reveal', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(appDatabase));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Open Settings'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dark'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(revealOverlay, findsOneWidget);
      // The new theme is already applied underneath the reveal.
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);

      await tester.pumpAndSettle();
      expect(revealOverlay, findsNothing);
    });

    testWidgets('reduced motion switches theme without the reveal', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(buildTestApp(appDatabase));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Open Settings'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dark'));
      await tester.pump();

      expect(revealOverlay, findsNothing);
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);
    });

    testWidgets('choosing Light in Settings applies the light theme', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(appDatabase));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Open Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.light);
    });

    testWidgets('choosing System follows the platform appearance', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(appDatabase));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Open Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('System'));
      await tester.pumpAndSettle();

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.system);
    });
  });
}
