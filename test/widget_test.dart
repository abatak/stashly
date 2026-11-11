import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/error/failures.dart';

import 'helpers/test_app.dart';
import 'helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;

  setUp(() => appDatabase = createInMemoryAppDatabase());
  tearDown(() => appDatabase.close());

  testWidgets('opens on Home once local storage is ready', (tester) async {
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();

    expect(find.text('Stashly'), findsOneWidget);
    expect(find.text('Quick actions'), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(3));

    await openLocationsTab(tester);
    expect(find.text('No locations yet'), findsOneWidget);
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
