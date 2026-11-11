import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_event_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_gallery_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_photo_repository_impl.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/data/repositories/item_status_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/tags/data/datasources/tag_local_data_source.dart';
import 'package:stashly/features/tags/data/repositories/tag_repository_impl.dart';
import 'package:stashly/features/search/presentation/widgets/search_filter_bar.dart';

import '../../../helpers/fake_photos.dart';
import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late LocationRepositoryImpl locations;
  late ItemRepositoryImpl items;
  late ItemStatusRepositoryImpl status;
  late TagRepositoryImpl tags;
  late InMemoryRecentSearchRepository recent;

  setUp(() {
    appDatabase = createInMemoryAppDatabase();
    locations = LocationRepositoryImpl(LocationLocalDataSource(appDatabase));
    final itemData = ItemLocalDataSource(appDatabase);
    items = ItemRepositoryImpl(itemData);
    status = ItemStatusRepositoryImpl(
      itemData,
      ItemEventLocalDataSource(appDatabase),
    );
    tags = TagRepositoryImpl(TagLocalDataSource(appDatabase));
    recent = InMemoryRecentSearchRepository();
  });

  tearDown(() => appDatabase.close());

  Future<void> openSearch(WidgetTester tester) async {
    await tester.pumpWidget(
      buildTestApp(appDatabase, recentSearchRepository: recent),
    );
    await tester.pumpAndSettle();
    await openSearchTab(tester);
  }

  testWidgets('a submitted search is remembered and can be run again', (
    tester,
  ) async {
    final office = await locations.createLocation(name: 'Office');
    await items.createItem(name: 'HDMI Adapter', locationId: office.id);
    await openSearch(tester);

    await tester.enterText(find.byType(TextField), 'hdmi');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('HDMI Adapter'), findsOneWidget);
    expect(recent.saved, ['hdmi']);

    await tapAndSettle(tester, find.byTooltip('Clear search'));
    expect(find.text('Recent'), findsOneWidget);

    await tapAndSettle(tester, find.text('hdmi'));
    expect(find.text('HDMI Adapter'), findsOneWidget);
  });

  testWidgets('recent searches can be removed one by one or cleared', (
    tester,
  ) async {
    recent.saved = ['keys', 'passport'];
    await openSearch(tester);

    await tapAndSettle(tester, find.byTooltip('Remove “keys” from recent'));
    expect(find.text('keys'), findsNothing);
    expect(recent.saved, ['passport']);

    await tapAndSettle(tester, find.text('Clear'));
    expect(find.text('Recent'), findsNothing);
    expect(recent.saved, isEmpty);
  });

  testWidgets('a tag from "Browse by tag" filters the results', (tester) async {
    final office = await locations.createLocation(name: 'Office');
    final cable = await items.createItem(
      name: 'Printer cable',
      locationId: office.id,
    );
    await items.createItem(name: 'Stapler', locationId: office.id);
    await tags.setItemTags(cable.id, ['cables']);
    await openSearch(tester);

    expect(find.text('Browse by tag'), findsOneWidget);
    expect(find.bySemanticsLabel('#cables, 1'), findsOneWidget);
    await tapAndSettle(tester, find.text('#cables'));

    expect(find.text('Printer cable'), findsOneWidget);
    expect(find.text('Stapler'), findsNothing);

    // The chosen tag shows in the filter row and can be removed there.
    expect(find.bySemanticsLabel('Remove cables tag'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.descendant(
        of: find.byType(SearchFilterBar),
        matching: find.text('#cables'),
      ),
    );
    expect(find.text('Browse by tag'), findsOneWidget);
  });

  testWidgets('lent and missing items need attention and open', (tester) async {
    final garage = await locations.createLocation(name: 'Garage');
    final drill = await items.createItem(name: 'Drill', locationId: garage.id);
    final keys = await items.createItem(
      name: 'Spare keys',
      locationId: garage.id,
    );
    await status.lendItem(drill.id, to: 'Ana');
    await status.markMissing(keys.id);
    await openSearch(tester);

    expect(find.text('Needs attention'), findsOneWidget);
    expect(find.text('Lent to Ana'), findsOneWidget);
    expect(find.text('Missing · last in Garage'), findsOneWidget);
    expect(find.bySemanticsLabel('Lent out, 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Missing, 1'), findsOneWidget);

    await tapAndSettle(tester, find.text('Spare keys'));
    expect(find.byTooltip('Edit item'), findsOneWidget);
  });

  testWidgets('"Has photo" shows only items with a photo; All resets', (
    tester,
  ) async {
    final office = await locations.createLocation(name: 'Office');
    final camera = await items.createItem(
      name: 'Camera',
      locationId: office.id,
    );
    await items.createItem(name: 'Cable', locationId: office.id);
    await ItemPhotoRepositoryImpl(
      ItemGalleryLocalDataSource(appDatabase),
      InMemoryItemPhotoDataSource(),
    ).addItemPhoto(camera.id, sourcePath: '/picked/camera.jpg');
    await openSearch(tester);

    await tapAndSettle(tester, find.text('Has photo'));
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Cable'), findsNothing);

    await tapAndSettle(tester, find.text('All'));
    expect(find.text('Camera'), findsNothing);
    expect(
      find.text('Search for an item or tag to find where you stored it.'),
      findsOneWidget,
    );
  });
}
