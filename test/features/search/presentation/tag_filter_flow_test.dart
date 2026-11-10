import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/search/presentation/providers/search_provider.dart';
import 'package:stashly/features/tags/data/datasources/tag_local_data_source.dart';
import 'package:stashly/features/tags/data/repositories/tag_repository_impl.dart';

import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;

  setUp(() => appDatabase = createInMemoryAppDatabase());
  tearDown(() => appDatabase.close());

  testWidgets('filters search results by tag and shows an empty state', (
    tester,
  ) async {
    final locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
    );
    final items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase));
    final tags = TagRepositoryImpl(TagLocalDataSource(appDatabase));
    final office = await locations.createLocation(name: 'Office');
    final adapter = await items.createItem(
      name: 'HDMI Adapter',
      locationId: office.id,
    );
    await items.createItem(name: 'Passport', locationId: office.id);
    await tags.setItemTags(adapter.id, ['cables']);

    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Search items'));
    await tester.pumpAndSettle();

    expect(find.text('All'), findsOneWidget);
    expect(find.text('#cables'), findsOneWidget);

    await tester.tap(find.text('#cables'));
    await tester.pumpAndSettle();
    expect(find.text('HDMI Adapter'), findsOneWidget);
    expect(find.text('Passport'), findsNothing);

    await tester.enterText(find.byType(TextField), 'pass');
    await tester.pump(SearchProvider.defaultDebounce);
    await tester.pumpAndSettle();
    expect(find.text('No items found'), findsOneWidget);
    expect(find.text('Try another tag or search.'), findsOneWidget);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(find.text('HDMI Adapter'), findsNothing);
    expect(find.text('Passport'), findsOneWidget);
  });
}
