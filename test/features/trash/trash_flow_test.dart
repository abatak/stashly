import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';

import '../../helpers/test_app.dart';
import '../../helpers/test_database.dart';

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

  Future<void> openTrash(WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();
    await tapAndSettle(tester, findOpenSettings());
    await tester.scrollUntilVisible(find.text('Trash'), 200);
    await tapAndSettle(tester, find.text('Trash'));
  }

  testWidgets('an empty trash explains what it is for', (tester) async {
    await openTrash(tester);

    expect(find.text('The trash is empty'), findsOneWidget);
    expect(find.byTooltip('Empty trash'), findsNothing);
  });

  testWidgets('restore, delete forever and empty the trash', (tester) async {
    final garage = await locations.createLocation(name: 'Garage');
    for (final name in ['Drill', 'Saw', 'Hammer']) {
      final item = await items.createItem(name: name, locationId: garage.id);
      await items.trashItem(item.id);
    }
    await openTrash(tester);

    expect(find.text('Drill'), findsOneWidget);
    expect(find.text('30 days left'), findsNWidgets(3));

    await tapAndSettle(tester, find.byTooltip('Restore “Drill”'));
    expect(find.text('Restored “Drill”.'), findsOneWidget);
    expect(find.text('Drill'), findsNothing);
    expect(await items.getItemsByLocation(garage.id), hasLength(1));

    await tapAndSettle(tester, find.byTooltip('Delete “Saw” forever'));
    expect(find.text('Delete “Saw” forever?'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.widgetWithText(FilledButton, 'Delete forever'),
    );
    expect(find.text('Deleted “Saw” for good.'), findsOneWidget);
    expect(find.text('Saw'), findsNothing);

    await tapAndSettle(tester, find.byTooltip('Empty trash'));
    expect(find.text('Empty the trash?'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.widgetWithText(FilledButton, 'Empty trash'),
    );
    expect(find.text('The trash is empty'), findsOneWidget);
    expect(await items.getTrashedItems(), isEmpty);
  });
}
