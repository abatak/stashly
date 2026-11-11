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
  late LocationRepositoryImpl locations;
  late ItemRepositoryImpl items;

  setUp(() {
    appDatabase = createInMemoryAppDatabase();
    locations = LocationRepositoryImpl(LocationLocalDataSource(appDatabase));
    items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase));
  });

  tearDown(() => appDatabase.close());

  Future<void> goBack(WidgetTester tester) =>
      tapAndSettle(tester, find.byType(BackButton));

  testWidgets('add, open, move, edit and delete an item', (tester) async {
    final office = await locations.createLocation(name: 'Office');
    final bedroom = await locations.createLocation(name: 'Bedroom');
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();
    await openLocationsTab(tester);

    // Open a location and add an item to it.
    await tapAndSettle(tester, findLocationNamed('Office'));
    expect(find.text('Nothing inside “Office” yet'), findsOneWidget);

    await tapAndSettle(tester, find.text('Add item'));
    expect(find.text('New item'), findsOneWidget);
    expect(find.text('Office'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Item name'),
      '  HDMI Adapter ',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Notes (optional)'),
      'USB-C to HDMI',
    );
    await tapAndSettle(tester, find.text('Save item'));

    expect(find.text('Items'), findsOneWidget);
    expect(find.text('HDMI Adapter'), findsOneWidget);
    expect(await items.getItemsByLocation(office.id), hasLength(1));

    // Open the item.
    await tapAndSettle(tester, find.text('HDMI Adapter'));
    expect(find.text('USB-C to HDMI'), findsOneWidget);
    expect(find.text('Office'), findsOneWidget);

    // Move it to another location through the picker.
    await tapAndSettle(tester, find.text('Move'));
    expect(find.text('Store in “Office”'), findsOneWidget);
    await tapAndSettle(tester, find.byTooltip('Up one level'));
    await tapAndSettle(tester, find.text('Bedroom'));
    await tapAndSettle(tester, find.text('Store in “Bedroom”'));

    expect(find.text('Moved to “Bedroom”.'), findsOneWidget);
    expect(find.text('Bedroom'), findsOneWidget);

    // The old location no longer shows it; the new one does.
    await goBack(tester);
    expect(find.text('HDMI Adapter'), findsNothing);
    expect(find.text('Nothing inside “Office” yet'), findsOneWidget);

    await goBack(tester);
    await tapAndSettle(tester, findLocationNamed('Bedroom'));
    expect(find.text('HDMI Adapter'), findsOneWidget);

    // Edit it.
    await tapAndSettle(tester, find.text('HDMI Adapter'));
    await tapAndSettle(tester, find.byTooltip('Edit item'));
    expect(find.text('Edit item'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Item name'),
      'USB-C HDMI Adapter',
    );
    await tapAndSettle(tester, find.text('Save changes'));
    expect(find.text('USB-C HDMI Adapter'), findsOneWidget);

    // Delete it.
    await tapAndSettle(tester, find.byTooltip('Delete item'));
    expect(find.text('Delete “USB-C HDMI Adapter”?'), findsOneWidget);
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Delete'));

    expect(
      find.text('Moved “USB-C HDMI Adapter” to the trash.'),
      findsOneWidget,
    );
    expect(find.text('Nothing inside “Bedroom” yet'), findsOneWidget);
    expect(await items.getItemsByLocation(bedroom.id), isEmpty);
    expect(await items.getAllItems(), isEmpty);

    // Undo brings it straight back into the list.
    await tapAndSettle(tester, find.text('Undo'));
    expect(find.text('Restored “USB-C HDMI Adapter”.'), findsOneWidget);
    expect(find.text('USB-C HDMI Adapter'), findsOneWidget);
    expect(await items.getItemsByLocation(bedroom.id), hasLength(1));
  });

  testWidgets('keeps the form open and explains an invalid name', (
    tester,
  ) async {
    await locations.createLocation(name: 'Office');
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();
    await openLocationsTab(tester);

    await tapAndSettle(tester, findLocationNamed('Office'));
    await tapAndSettle(tester, find.text('Add item'));
    await tester.enterText(find.widgetWithText(TextField, 'Item name'), '   ');
    await tapAndSettle(tester, find.text('Save item'));

    expect(find.text('Enter a name for the item.'), findsOneWidget);
    expect(find.text('New item'), findsOneWidget);
    expect(await items.getAllItems(), isEmpty);
  });

  testWidgets('shows child locations and items in separate sections', (
    tester,
  ) async {
    final office = await locations.createLocation(name: 'Office');
    await locations.createLocation(name: 'Desk', parentId: office.id);
    await items.createItem(name: 'Printer Cable', locationId: office.id);
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();
    await openLocationsTab(tester);

    await tapAndSettle(tester, findLocationNamed('Office'));

    // The section header, plus the label of the Locations tab.
    expect(find.text('Locations'), findsNWidgets(2));
    expect(find.text('Desk'), findsOneWidget);
    expect(find.text('Items'), findsOneWidget);
    expect(find.text('Printer Cable'), findsOneWidget);
  });
}
