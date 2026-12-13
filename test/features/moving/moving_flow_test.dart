import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/moving/data/repositories/move_repository_impl.dart';

import '../../helpers/fake_labels.dart';
import '../../helpers/test_app.dart';
import '../../helpers/test_database.dart';

import 'package:stashly/features/moving/data/datasources/move_local_data_source.dart';

void main() {
  late AppDatabase appDatabase;
  late MoveRepositoryImpl moves;

  setUp(() {
    appDatabase = createInMemoryAppDatabase();
    moves = MoveRepositoryImpl(MoveLocalDataSource(appDatabase));
  });
  tearDown(() => appDatabase.close());

  Future<void> openMovingMode(
    WidgetTester tester, {
    RecordingLabelPrinter? printer,
  }) async {
    await tester.pumpWidget(buildTestApp(appDatabase, labelPrinter: printer));
    await tester.pumpAndSettle();
    await openLocationsTab(tester);
    await tapAndSettle(tester, find.text('Moving house?'));
  }

  Finder box(int number) => find.bySemanticsLabel(
    RegExp('^Box $number, (unpacked|not unpacked yet)\$'),
  );

  testWidgets('start a move, tick boxes off and add more', (tester) async {
    await openMovingMode(tester);
    expect(find.text('Moving mode'), findsOneWidget);

    await tapAndSettle(tester, find.text('Start a move'));
    await tester.enterText(find.byType(TextField), 'New flat');
    await tapAndSettle(tester, find.text('5'));
    await tapAndSettle(tester, find.byTooltip('More boxes'));
    await tapAndSettle(tester, find.text('Create'));

    // Straight into the new move with its numbered boxes.
    expect(find.text('New flat'), findsOneWidget);
    expect(find.text('0 of 6 unpacked · 0 items'), findsOneWidget);
    expect(find.text('Box 1'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Box 6'), 200);
    expect(find.text('Box 6'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Box 1'), -200);

    await tapAndSettle(tester, find.byType(Checkbox).first);
    expect(find.text('1 of 6 unpacked · 0 items'), findsOneWidget);
    expect(box(1), findsOneWidget);
    expect(tester.getSemantics(box(1)).label, 'Box 1, unpacked');

    await tapAndSettle(tester, find.text('Add boxes'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Add boxes'));
    expect(find.text('1 of 11 unpacked · 0 items'), findsOneWidget);
    final saved = await moves.getMoves();
    expect(saved.single.boxCount, 11);
  });

  testWidgets('prints every box label in one go', (tester) async {
    final id = await moves.createMove(
      name: 'Move',
      boxCount: 3,
      boxName: (n) => 'Box $n',
    );
    final printer = RecordingLabelPrinter();
    await openMovingMode(tester, printer: printer);
    await tapAndSettle(tester, find.text('Move'));
    expect((await moves.getMove(id))!.boxCount, 3);

    await tester.tap(find.text('Print all labels'));
    // Labels are rendered to images, which needs real async work.
    for (var i = 0; i < 10 && printer.printedSheets.isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(printer.printedSheets, [('Move', 3)]);
    expect(find.text('Print all labels'), findsOneWidget);
  });

  testWidgets('removing empty unpacked boxes keeps the rest', (tester) async {
    final id = await moves.createMove(
      name: 'Move',
      boxCount: 2,
      boxName: (n) => 'Box $n',
    );
    final first = (await moves.getBoxes(id)).first;
    await moves.setUnpacked(first.id, unpacked: true);
    await openMovingMode(tester);
    await tapAndSettle(tester, find.text('Move'));

    await tapAndSettle(tester, find.byIcon(Icons.more_vert));
    await tapAndSettle(tester, find.text('Remove empty boxes').last);
    await tapAndSettle(
      tester,
      find.widgetWithText(FilledButton, 'Remove empty boxes'),
    );

    expect(find.text('1 box removed'), findsOneWidget);
    expect(find.text('Box 1'), findsNothing);
    expect(find.text('Box 2'), findsOneWidget);
  });
}
