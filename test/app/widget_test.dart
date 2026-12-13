import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/errors/failures.dart';
import 'package:stashly/app/shell/app_navigation_bar.dart';
import 'package:stashly/features/home/presentation/screens/home_screen.dart';

import '../helpers/test_app.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;

  setUp(() {
    appDatabase = createInMemoryAppDatabase();
    PackageInfo.setMockInitialValues(
      appName: 'Stashly',
      packageName: 'stashly',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });
  tearDown(() => appDatabase.close());

  testWidgets('opens on Home once local storage is ready', (tester) async {
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Your spaces'), findsOneWidget);
    expect(find.byType(AppNavigationBar), findsOneWidget);
    // The top shows the app's icon instead of a greeting.
    expect(find.bySemanticsLabel('About Stashly'), findsOneWidget);
    expect(find.textContaining('Good '), findsNothing);

    await tester.tap(find.byType(Image).first);
    await tester.pumpAndSettle();
    expect(find.text('Antonio Batak'), findsOneWidget);
    expect(find.text('1.0'), findsOneWidget);
    expect(find.text('2026'), findsOneWidget);
    // The X closes it.
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Antonio Batak'), findsNothing);

    // So does a tap anywhere else on the screen.
    await tester.tap(find.byType(Image).first);
    await tester.pumpAndSettle();
    expect(find.text('Antonio Batak'), findsOneWidget);
    await tester.tapAt(const Offset(5, 300));
    await tester.pumpAndSettle();
    expect(find.text('Antonio Batak'), findsNothing);

    await openLocationsTab(tester);
    expect(find.text('Map out your home'), findsOneWidget);
  });

  testWidgets('shows a retry action when startup fails', (tester) async {
    await tester.pumpWidget(
      buildTestApp(appDatabase, startupFailure: const DatabaseFailure()),
    );
    await tester.pumpAndSettle();

    expect(find.text(const DatabaseFailure().message), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Try again'), findsOneWidget);
  });
}
