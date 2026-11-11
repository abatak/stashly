import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/search/presentation/providers/search_provider.dart';

import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late LocationRepositoryImpl locations;
  late ItemRepositoryImpl items;

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    locations = LocationRepositoryImpl(LocationLocalDataSource(appDatabase));
    items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase));
  });

  tearDown(() => appDatabase.close());

  Future<void> goBack(WidgetTester tester) =>
      tapAndSettle(tester, find.byType(BackButton));

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump(SearchProvider.defaultDebounce);
    await tester.pumpAndSettle();
  }

  testWidgets('find an item, then follow it through move, rename, delete', (
    tester,
  ) async {
    final home = await locations.createLocation(name: 'Home');
    final office = await locations.createLocation(
      name: 'Office',
      parentId: home.id,
    );
    final desk = await locations.createLocation(
      name: 'Desk',
      parentId: office.id,
    );
    await locations.createLocation(name: 'Drawer 2', parentId: desk.id);
    await locations.createLocation(name: 'Shelf', parentId: home.id);
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();
    await openLocationsTab(tester);

    // Store a new item in Home → Office → Desk → Drawer 2.
    await tapAndSettle(tester, findLocationNamed('Home'));
    for (final name in ['Office', 'Desk', 'Drawer 2']) {
      await tapAndSettle(tester, find.text(name));
    }
    await tapAndSettle(tester, find.text('Add item'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Item name'),
      'HDMI Adapter',
    );
    await tapAndSettle(tester, find.text('Save item'));

    // Search shows where it is stored.
    await openSearchTab(tester);
    expect(
      find.text('Search for an item or tag to find where you stored it.'),
      findsOneWidget,
    );

    await search(tester, 'hdmi');
    expect(find.text('HDMI Adapter'), findsOneWidget);
    expect(find.text('Home → Office → Desk → Drawer 2'), findsOneWidget);

    // Move it from its details screen; the search reflects the new place.
    await tapAndSettle(tester, find.text('HDMI Adapter'));
    await tapAndSettle(tester, find.text('Move'));
    for (var i = 0; i < 3; i++) {
      await tapAndSettle(tester, find.byTooltip('Up one level'));
    }
    await tapAndSettle(tester, find.text('Shelf'));
    await tapAndSettle(tester, find.text('Store in “Shelf”'));
    await goBack(tester);

    expect(find.text('Home → Shelf'), findsOneWidget);
    expect(find.text('Home → Office → Desk → Drawer 2'), findsNothing);

    // Rename it; only the new name matches.
    await tapAndSettle(tester, find.text('HDMI Adapter'));
    await tapAndSettle(tester, find.byTooltip('Edit item'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Item name'),
      'Video Adapter',
    );
    await tapAndSettle(tester, find.text('Save changes'));
    await goBack(tester);

    expect(find.text('No items found'), findsOneWidget);
    await search(tester, 'video');
    expect(find.text('Video Adapter'), findsOneWidget);
    expect(find.text('Home → Shelf'), findsOneWidget);

    // Delete it; the search no longer finds it.
    await tapAndSettle(tester, find.text('Video Adapter'));
    await tapAndSettle(tester, find.byTooltip('Delete item'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Delete'));

    expect(find.text('No items found'), findsOneWidget);
    expect(find.text('Video Adapter'), findsNothing);
    expect(await items.getAllItems(), isEmpty);

    // Clearing shows the searches that led to an item, newest first.
    await tapAndSettle(tester, find.byTooltip('Clear search'));
    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('video'), findsOneWidget);
    expect(find.text('hdmi'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('video')).dy,
      lessThan(tester.getTopLeft(find.text('hdmi')).dy),
    );
  });

  testWidgets('matches mixed case and opens the item', (tester) async {
    final office = await locations.createLocation(name: 'Office');
    await items.createItem(name: 'HDMI Adapter', locationId: office.id);
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();

    await openSearchTab(tester);
    await search(tester, 'HdMi');

    expect(find.text('HDMI Adapter'), findsOneWidget);
    expect(find.text('Office'), findsOneWidget);

    await tapAndSettle(tester, find.text('HDMI Adapter'));
    expect(find.byTooltip('Edit item'), findsOneWidget);
    expect(find.text('Office'), findsWidgets);
  });

  testWidgets('searches immediately from the keyboard search key', (
    tester,
  ) async {
    final office = await locations.createLocation(name: 'Office');
    await items.createItem(name: '100% Cotton Shirt', locationId: office.id);
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();

    await openSearchTab(tester);
    await tester.enterText(find.byType(TextField), '%');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('100% Cotton Shirt'), findsOneWidget);
    expect(find.text('Office'), findsOneWidget);
  });
}
