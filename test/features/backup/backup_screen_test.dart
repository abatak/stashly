import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/errors/failures.dart';
import 'package:stashly/features/home/presentation/screens/home_screen.dart';

import '../../helpers/fake_backup.dart';
import '../../helpers/test_app.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late FakeBackupService backups;

  setUp(() {
    appDatabase = createInMemoryAppDatabase();
    backups = FakeBackupService();
  });

  tearDown(() => appDatabase.close());

  Future<void> openBackup(WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp(appDatabase, backupService: backups));
    await tester.pumpAndSettle();
    await openSettings(tester);
    await tester.scrollUntilVisible(find.text('Backup & restore'), 200);
    await tapAndSettle(tester, find.text('Backup & restore'));
  }

  testWidgets('make a backup and see when it was made', (tester) async {
    await openBackup(tester);
    expect(find.text('No backup yet'), findsOneWidget);

    await tapAndSettle(tester, find.text('Make backup'));

    expect(backups.created, 1);
    expect(find.text('Backup created.'), findsOneWidget);
    expect(find.text('Last backup: Nov 10, 2026'), findsOneWidget);
  });

  testWidgets('restore asks first and can be cancelled', (tester) async {
    await openBackup(tester);

    await tapAndSettle(tester, find.text('Choose backup file'));
    expect(find.text('Restore the backup from Nov 1, 2026?'), findsOneWidget);
    expect(find.textContaining('12 items and 3 photos'), findsOneWidget);
    await tapAndSettle(tester, find.text('Cancel'));

    expect(backups.restored, 0);
    expect(backups.discarded, 1);
  });

  testWidgets('an unusable file is explained', (tester) async {
    backups.prepareFailure = const ValidationFailure(
      'This file isn’t a Stashly backup.',
    );
    await openBackup(tester);

    await tapAndSettle(tester, find.text('Choose backup file'));

    expect(find.text('This file isn’t a Stashly backup.'), findsOneWidget);
    expect(backups.restored, 0);
  });

  testWidgets('restoring returns home with the new data', (tester) async {
    await openBackup(tester);

    await tapAndSettle(tester, find.text('Choose backup file'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Restore'));

    expect(backups.restored, 1);
    expect(find.text('Backup restored.'), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
