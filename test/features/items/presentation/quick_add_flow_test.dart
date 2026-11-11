import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/tags/data/datasources/tag_local_data_source.dart';
import 'package:stashly/features/tags/data/repositories/tag_repository_impl.dart';

import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late LocationRepositoryImpl locations;
  late ItemRepositoryImpl items;
  late TagRepositoryImpl tags;

  setUp(() {
    appDatabase = createInMemoryAppDatabase();
    locations = LocationRepositoryImpl(LocationLocalDataSource(appDatabase));
    items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase));
    tags = TagRepositoryImpl(TagLocalDataSource(appDatabase));
  });

  tearDown(() => appDatabase.close());

  testWidgets('quick-adds an item with a location, notes and tags', (
    tester,
  ) async {
    await locations.createLocation(name: 'Office');
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();

    expect(find.text('Your spaces'), findsOneWidget);
    expect(find.text('Nothing added yet'), findsOneWidget);

    await openQuickAdd(tester);
    expect(find.text('What is it?'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'What is it?'),
      'HDMI Adapter',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Notes (optional)'),
      'USB-C to HDMI',
    );
    await tapAndSettle(tester, find.text('Choose a location'));
    await tapAndSettle(tester, find.text('Office'));
    await tapAndSettle(tester, find.text('Store in “Office”'));

    await tester.enterText(
      find.widgetWithText(TextField, 'Add tag'),
      'electronics',
    );
    await tapAndSettle(tester, find.byTooltip('Add tag'));
    await tester.enterText(find.widgetWithText(TextField, 'Add tag'), 'cables');
    await tapAndSettle(tester, find.byTooltip('Add tag'));
    await tapAndSettle(tester, find.text('Save item'));

    expect(find.text('HDMI Adapter'), findsOneWidget);
    // Back on Home, the new item leads "Recently stashed" with its place,
    // and the Office card counts it.
    expect(find.text('Office'), findsWidgets);
    expect(find.text('1 item'), findsOneWidget);
    expect(find.bySemanticsLabel('1 item'), findsOneWidget);

    final saved = (await items.getAllItems()).single;
    expect(saved.notes, 'USB-C to HDMI');
    expect((await tags.getTagsForItem(saved.id)).map((tag) => tag.name), [
      'cables',
      'electronics',
    ]);
  });
}
