import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_event_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/data/repositories/item_status_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/search/presentation/pages/search_page.dart';

import '../helpers/test_app.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late LocationRepositoryImpl locations;
  late ItemRepositoryImpl items;
  late ItemStatusRepositoryImpl status;

  setUp(() {
    appDatabase = createInMemoryAppDatabase();
    locations = LocationRepositoryImpl(LocationLocalDataSource(appDatabase));
    final itemData = ItemLocalDataSource(appDatabase);
    items = ItemRepositoryImpl(itemData);
    status = ItemStatusRepositoryImpl(
      itemData,
      ItemEventLocalDataSource(appDatabase),
    );
  });

  tearDown(() => appDatabase.close());

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();
  }

  Finder inDrawer(Finder finder) =>
      find.descendant(of: find.byType(Drawer), matching: finder);

  testWidgets('tabs keep their place and the open tab resets on a re-tap', (
    tester,
  ) async {
    final garage = await locations.createLocation(name: 'Garage');
    await locations.createLocation(name: 'Shelf', parentId: garage.id);
    await pumpApp(tester);

    await openLocationsTab(tester);
    await tapAndSettle(tester, findLocationNamed('Garage'));
    expect(find.text('Shelf'), findsOneWidget);

    await openSearchTab(tester);
    expect(find.byType(SearchPage), findsOneWidget);

    // Coming back shows Garage again, not the root list.
    await openLocationsTab(tester);
    expect(find.text('Shelf'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);

    // Tapping the open tab goes back to its first screen.
    await openLocationsTab(tester);
    expect(findLocationNamed('Garage'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('back on another tab returns Home first', (tester) async {
    await pumpApp(tester);
    await openSearchTab(tester);
    expect(find.byType(SearchPage), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Quick actions'), findsOneWidget);
  });

  testWidgets('the home menu opens locations, scan and quick add', (
    tester,
  ) async {
    await locations.createLocation(name: 'Garage');
    await pumpApp(tester);

    expect(find.bySemanticsLabel('Locations. 1 place'), findsOneWidget);
    await tapAndSettle(tester, find.bySemanticsLabel('Locations. 1 place'));
    expect(findLocationNamed('Garage'), findsOneWidget);

    await openHomeTab(tester);
    await tapAndSettle(tester, find.text('Scan label'));
    expect(find.byTooltip('Flashlight'), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));

    await openQuickAdd(tester);
    expect(find.text('What is it?'), findsOneWidget);
  });

  testWidgets('the side menu opens history, trash and settings', (
    tester,
  ) async {
    await pumpApp(tester);

    await openMenu(tester);
    expect(inDrawer(find.text('History')), findsOneWidget);
    expect(inDrawer(find.text('Trash')), findsOneWidget);
    expect(inDrawer(find.text('Settings')), findsOneWidget);

    await tapAndSettle(tester, inDrawer(find.text('Trash')));
    expect(find.text('Trash'), findsOneWidget);
    expect(find.byType(Drawer), findsNothing);
    await tapAndSettle(tester, find.byType(BackButton));

    await openMenu(tester);
    await tapAndSettle(tester, inDrawer(find.text('History')));
    expect(find.text('Nothing has happened yet'), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));

    await openSettings(tester);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('history lists what happened to every item', (tester) async {
    final garage = await locations.createLocation(name: 'Garage');
    final attic = await locations.createLocation(name: 'Attic');
    final drill = await items.createItem(name: 'Drill', locationId: garage.id);
    final saw = await items.createItem(name: 'Saw', locationId: attic.id);
    await status.lendItem(drill.id, to: 'Ana');
    await items.trashItem(saw.id);
    await pumpApp(tester);

    await openMenu(tester);
    await tapAndSettle(tester, inDrawer(find.text('History')));

    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Lent to Ana'), findsOneWidget);
    expect(find.text('Moved to the trash'), findsOneWidget);
    // Both of the saw's entries say it is in the trash now.
    expect(find.text('In the trash'), findsNWidgets(2));
    expect(find.text('Added to Garage'), findsOneWidget);
    expect(find.text('Added to Attic'), findsOneWidget);

    // An entry opens its item.
    await tapAndSettle(tester, find.text('Lent to Ana'));
    expect(find.byTooltip('Edit item'), findsOneWidget);
    expect(find.text('Drill'), findsWidgets);
  });
}
