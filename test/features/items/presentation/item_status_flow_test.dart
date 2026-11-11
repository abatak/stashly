import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/domain/entities/item.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';

import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late ItemRepositoryImpl items;
  late LocationRepositoryImpl locations;

  setUp(() {
    appDatabase = createInMemoryAppDatabase();
    items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase));
    locations = LocationRepositoryImpl(LocationLocalDataSource(appDatabase));
  });

  tearDown(() => appDatabase.close());

  Future<void> goBack(WidgetTester tester) =>
      tapAndSettle(tester, find.byType(BackButton));

  testWidgets('lend, see it everywhere, then get it back', (tester) async {
    final garage = await locations.createLocation(name: 'Garage');
    final drill = await items.createItem(name: 'Drill', locationId: garage.id);
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();
    await openLocationsTab(tester);
    await tapAndSettle(tester, findLocationNamed('Garage'));
    await tapAndSettle(tester, find.text('Drill'));
    expect(find.text('In place'), findsOneWidget);

    await tapAndSettle(tester, find.widgetWithText(TextButton, 'Lend'));
    expect(find.text('Lend “Drill”'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Ana');
    await tester.pump();
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Lend'));

    expect(find.text('Lent “Drill” to Ana.'), findsOneWidget);
    expect(find.text('Lent to Ana'), findsWidgets);
    expect((await items.getItemById(drill.id))!.status, ItemStatus.lent);
    // The history card shows the lending and the creation.
    await tester.ensureVisible(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Added to Garage'), findsOneWidget);

    // The list row and the home screen point to the lent item.
    await goBack(tester);
    expect(find.text('Lent to Ana'), findsOneWidget);
    await goBack(tester);
    // Home was loaded before the loan; switching tabs refreshes its menu.
    await openHomeTab(tester);
    expect(find.bySemanticsLabel('1 Lent out'), findsOneWidget);
    await tapAndSettle(tester, find.bySemanticsLabel('1 Lent out'));
    expect(find.text('Drill'), findsOneWidget);

    await tapAndSettle(tester, find.text('Drill'));
    await tapAndSettle(tester, find.text('It’s back'));
    expect(find.text('“Drill” is back.'), findsOneWidget);
    expect(find.text('In place'), findsOneWidget);
  });

  testWidgets('missing, then found somewhere else', (tester) async {
    final garage = await locations.createLocation(name: 'Garage');
    await locations.createLocation(name: 'Attic');
    final drill = await items.createItem(name: 'Drill', locationId: garage.id);
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();
    await openLocationsTab(tester);
    await tapAndSettle(tester, findLocationNamed('Garage'));
    await tapAndSettle(tester, find.text('Drill'));

    await tapAndSettle(tester, find.text('Can’t find it'));
    expect(find.text('Marked “Drill” as missing.'), findsOneWidget);
    expect(find.text('Missing'), findsOneWidget);

    await tapAndSettle(tester, find.text('Found it'));
    expect(find.text('Where was it?'), findsOneWidget);
    await tapAndSettle(tester, find.text('Somewhere else…'));
    await tapAndSettle(tester, find.byTooltip('Up one level'));
    await tapAndSettle(tester, find.text('Attic'));
    await tapAndSettle(tester, find.text('Store in “Attic”'));

    expect(find.text('Glad you found “Drill”!'), findsOneWidget);
    expect(find.text('Attic'), findsWidgets);
    final found = (await items.getItemById(drill.id))!;
    expect(found.status, ItemStatus.inPlace);
    expect(found.locationId, isNot(garage.id));
  });
}
