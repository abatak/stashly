import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/search/presentation/providers/search_provider.dart';

import '../../../helpers/fake_speech.dart';
import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late LocationRepositoryImpl locations;
  late ItemRepositoryImpl items;
  late FakeSpeechService speech;

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    locations = LocationRepositoryImpl(LocationLocalDataSource(appDatabase));
    items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase));
    speech = FakeSpeechService();

    final office = await locations.createLocation(name: 'Office');
    await items.createItem(name: 'HDMI Adapter', locationId: office.id);
  });

  tearDown(() {
    speech.dispose();
    return appDatabase.close();
  });

  testWidgets('voice search uses the existing SQLite search', (tester) async {
    await tester.pumpWidget(buildTestApp(appDatabase, speechService: speech));
    await tester.pumpAndSettle();

    await tapAndSettle(tester, find.byTooltip('Search items'));
    expect(
      find.text('Search for an item or tag to find where you stored it.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Start voice input'));
    await tester.pump();
    expect(find.text('Listening…'), findsOneWidget);

    speech.emit('HDMI adapter', isFinal: true);
    await tester.pump();
    await tester.pump(SearchProvider.defaultDebounce);
    await tester.pumpAndSettle();

    expect(find.text('Listening…'), findsNothing);
    expect(find.text('HDMI Adapter'), findsOneWidget);
    expect(find.text('Office'), findsOneWidget);
  });
}
