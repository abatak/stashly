import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';

import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late LocationRepositoryImpl repository;

  setUp(() {
    appDatabase = createInMemoryAppDatabase();
    repository = LocationRepositoryImpl(LocationLocalDataSource(appDatabase));
  });

  tearDown(() => appDatabase.close());

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();
    await openLocationsTab(tester);
  }

  /// The header button on the Places tab, or the section button inside a
  /// location.
  Future<void> addLocation(WidgetTester tester, String name) async {
    final header = find.byTooltip('Add location');
    await tapAndSettle(
      tester,
      header.evaluate().isNotEmpty ? header : find.text('Add location'),
    );
    await tester.enterText(find.byType(TextField), name);
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Add'));
  }

  Future<void> openMenuAction(
    WidgetTester tester,
    String locationName,
    String action,
  ) async {
    await tapAndSettle(tester, find.byTooltip('Options for $locationName'));
    await tapAndSettle(tester, find.text(action));
  }

  Future<void> goBack(WidgetTester tester) async {
    await tapAndSettle(tester, find.byType(BackButton));
  }

  testWidgets('shows an empty root level with an add action', (tester) async {
    await pumpApp(tester);

    expect(find.text('Map out your home'), findsOneWidget);
    expect(find.text('Start with a room'), findsOneWidget);
    expect(find.byTooltip('Add location'), findsOneWidget);
    expect(find.text('Custom location'), findsOneWidget);
  });

  testWidgets('a room template adds that room in one tap', (tester) async {
    await pumpApp(tester);

    await tapAndSettle(tester, find.bySemanticsLabel('Add Bedroom'));

    expect(find.text('Added “Bedroom”.'), findsOneWidget);
    expect(findLocationNamed('Bedroom'), findsOneWidget);
    expect(find.text('Add a room'), findsOneWidget);
    expect(find.bySemanticsLabel('Add Bedroom'), findsNothing);
    expect((await repository.getChildLocations(null)).map((l) => l.name), [
      'Bedroom',
    ]);
  });

  testWidgets('custom location asks for a name', (tester) async {
    await pumpApp(tester);

    await tapAndSettle(tester, find.text('Custom location'));
    await tester.enterText(find.byType(TextField), 'Attic');
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Add'));

    expect(findLocationNamed('Attic'), findsOneWidget);
  });

  testWidgets('builds and navigates a nested hierarchy', (tester) async {
    await pumpApp(tester);

    await addLocation(tester, 'Home');
    expect(findLocationNamed('Home'), findsOneWidget);

    await tapAndSettle(tester, findLocationNamed('Home'));
    expect(find.text('Nothing inside “Home” yet'), findsOneWidget);

    await addLocation(tester, 'Bedroom');
    await tester.tap(find.text('Bedroom'));
    await tester.pumpAndSettle();
    expect(find.text('Home / Bedroom'), findsOneWidget);

    await addLocation(tester, 'Wardrobe');
    await tester.tap(find.text('Wardrobe'));
    await tester.pumpAndSettle();
    expect(find.text('Home / Bedroom / Wardrobe'), findsOneWidget);
    expect(find.text('Nothing inside “Wardrobe” yet'), findsOneWidget);

    await goBack(tester);
    expect(find.text('Home / Bedroom'), findsOneWidget);
    expect(find.text('Wardrobe'), findsOneWidget);

    await goBack(tester);
    expect(find.text('Bedroom'), findsOneWidget);

    await goBack(tester);
    expect(find.byType(BackButton), findsNothing);
    expect(findLocationNamed('Home'), findsOneWidget);
  });

  testWidgets('keeps the dialog open and explains invalid names', (
    tester,
  ) async {
    await repository.createLocation(name: 'Home');
    await pumpApp(tester);

    await addLocation(tester, '   ');
    expect(find.text('Enter a name for the location.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'home');
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    expect(
      find.text('A location with this name already exists here.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('renames a location', (tester) async {
    await repository.createLocation(name: 'Wardrobe');
    await pumpApp(tester);

    await openMenuAction(tester, 'Wardrobe', 'Rename');
    await tester.enterText(find.byType(TextField), 'Closet');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('Closet'), findsOneWidget);
    expect(find.text('Wardrobe'), findsNothing);
  });

  testWidgets('deletes an empty location after confirmation', (tester) async {
    await repository.createLocation(name: 'Garage');
    await pumpApp(tester);

    await openMenuAction(tester, 'Garage', 'Delete');
    expect(find.text('Delete “Garage”?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Deleted “Garage”.'), findsOneWidget);
    expect(find.text('Map out your home'), findsOneWidget);
  });

  testWidgets('explains why a location with sub-locations stays', (
    tester,
  ) async {
    final home = await repository.createLocation(name: 'Home');
    await repository.createLocation(name: 'Bedroom', parentId: home.id);
    await pumpApp(tester);

    await openMenuAction(tester, 'Home', 'Delete');

    expect(find.text('Can’t delete “Home”'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.textContaining('1 location'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(findLocationNamed('Home'), findsOneWidget);
  });

  testWidgets('explains why a location with items stays', (tester) async {
    final drawer = await repository.createLocation(name: 'Drawer');
    await ItemRepositoryImpl(ItemLocalDataSource(appDatabase))
        .createItem(name: 'Passport', locationId: drawer.id);
    await pumpApp(tester);

    await openMenuAction(tester, 'Drawer', 'Delete');

    expect(find.text('Can’t delete “Drawer”'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.textContaining('1 item'),
      ),
      findsOneWidget,
    );
  });
}
