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
  late RecordingItemShare share;

  setUp(() {
    appDatabase = createInMemoryAppDatabase();
    share = RecordingItemShare();
  });

  tearDown(() => appDatabase.close());

  testWidgets('shares an item as plain text from its details screen', (
    tester,
  ) async {
    final locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
    );
    final items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase));
    final office = await locations.createLocation(name: 'Office');
    final desk = await locations.createLocation(
      name: 'Desk',
      parentId: office.id,
    );
    final item = await items.createItem(
      name: 'HDMI Adapter',
      locationId: desk.id,
      notes: 'USB-C to HDMI adapter',
    );
    await TagRepositoryImpl(TagLocalDataSource(appDatabase))
        .setItemTags(item.id, ['electronics']);

    await tester.pumpWidget(buildTestApp(appDatabase, itemShare: share));
    await tester.pumpAndSettle();
    await openLocationsTab(tester);
    await tapAndSettle(tester, findLocationNamed('Office'));
    await tapAndSettle(tester, find.text('Desk'));
    await tapAndSettle(tester, find.text('HDMI Adapter'));
    await tapAndSettle(tester, find.byTooltip('Share item'));

    expect(
      share.lastShared,
      'HDMI Adapter\n'
      '#electronics\n'
      '\n'
      'Location:\n'
      'Office → Desk\n'
      '\n'
      'Notes:\n'
      'USB-C to HDMI adapter',
    );
  });
}
