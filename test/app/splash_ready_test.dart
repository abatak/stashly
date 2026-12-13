import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/home/presentation/screens/home_screen.dart';
import 'package:stashly/features/settings/data/models/theme_preference.dart';
import 'package:stashly/features/settings/data/repositories/theme_settings_repository.dart';

import '../helpers/test_app.dart';
import '../helpers/test_database.dart';

/// Answers only when the test says so, like a slow disk.
class _SlowThemeRepository implements ThemeSettingsRepository {
  final Completer<ThemePreference> loaded = Completer();

  @override
  Future<ThemePreference> load() => loaded.future;

  @override
  Future<void> save(ThemePreference preference) async {}
}

void main() {
  late AppDatabase appDatabase;

  setUp(() => appDatabase = createInMemoryAppDatabase());
  tearDown(() => appDatabase.close());

  testWidgets('the splash is released once, after the settings load', (
    tester,
  ) async {
    final theme = _SlowThemeRepository();
    var released = 0;
    await tester.pumpWidget(
      buildTestApp(
        appDatabase,
        themeSettingsRepository: theme,
        onReady: () => released++,
      ),
    );
    await tester.pump();
    // Onboarding state and language are in, the theme is not yet.
    expect(released, 0);

    theme.loaded.complete(ThemePreference.dark);
    await tester.pumpAndSettle();
    expect(released, 1);
    expect(find.byType(HomeScreen), findsOneWidget);

    // Later changes do not release it again.
    await tester.pumpWidget(
      buildTestApp(appDatabase, onReady: () => released++),
    );
    await tester.pumpAndSettle();
    expect(released, 1);
  });
}
