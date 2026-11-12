import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_event_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/data/repositories/item_status_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/home/presentation/pages/home_page.dart';
import 'package:stashly/features/locations/presentation/pages/location_list_page.dart';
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

  testWidgets('re-tapping the open tab scrolls its first screen to the top', (
    tester,
  ) async {
    for (var i = 0; i < 25; i++) {
      await locations.createLocation(name: 'Place ${i + 1}');
    }
    await pumpApp(tester);
    await openLocationsTab(tester);

    ScrollPosition position() => tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(LocationListPage),
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is Scrollable &&
                      widget.axisDirection == AxisDirection.down,
                ),
              )
              .first,
        )
        .position;

    await tester.drag(find.byType(LocationListPage), const Offset(0, -800));
    await tester.pumpAndSettle();
    expect(position().pixels, greaterThan(0));

    await openLocationsTab(tester);
    expect(position().pixels, 0);
  });

  testWidgets('back on another tab returns Home first', (tester) async {
    await pumpApp(tester);
    await openSearchTab(tester);
    expect(find.byType(SearchPage), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('home opens places, scan, quick add and settings', (
    tester,
  ) async {
    await locations.createLocation(name: 'Garage');
    await pumpApp(tester);

    await tapAndSettle(tester, find.bySemanticsLabel('1 place'));
    expect(findLocationNamed('Garage'), findsOneWidget);

    await openHomeTab(tester);
    await tapAndSettle(tester, find.bySemanticsLabel('Scan label. Open a box'));
    expect(find.byTooltip('Flashlight'), findsOneWidget);
    await tapAndSettle(tester, find.byType(CloseButton));

    await tapAndSettle(
      tester,
      find.bySemanticsLabel('Stash an item. Snap it, name it, place it'),
    );
    expect(find.text('What is it?'), findsOneWidget);
    await tapAndSettle(tester, find.byType(CloseButton));

    await openQuickAdd(tester);
    expect(find.text('What is it?'), findsOneWidget);
    await tapAndSettle(tester, find.byType(CloseButton));

    await openSettings(tester);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('a place card on home opens that place', (tester) async {
    final garage = await locations.createLocation(name: 'Garage');
    await locations.createLocation(name: 'Shelf', parentId: garage.id);
    await items.createItem(name: 'Drill', locationId: garage.id);
    await pumpApp(tester);

    expect(find.text('1 item · 1 spot'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.bySemanticsLabel('Garage. 1 item · 1 spot'),
    );
    expect(find.text('Shelf'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
  });

  testWidgets('history is a tab and lists what happened to every item', (
    tester,
  ) async {
    final garage = await locations.createLocation(name: 'Garage');
    final attic = await locations.createLocation(name: 'Attic');
    final drill = await items.createItem(name: 'Drill', locationId: garage.id);
    final saw = await items.createItem(name: 'Saw', locationId: attic.id);
    await status.lendItem(drill.id, to: 'Ana');
    await items.trashItem(saw.id);
    await pumpApp(tester);

    await openHistoryTab(tester);
    expect(find.byType(BackButton), findsNothing);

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
