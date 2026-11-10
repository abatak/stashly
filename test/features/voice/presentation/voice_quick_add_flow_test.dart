import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';

import '../../../helpers/fake_speech.dart';
import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late LocationRepositoryImpl locations;
  late ItemRepositoryImpl items;
  late FakeSpeechService speech;

  setUp(() {
    appDatabase = createInMemoryAppDatabase();
    locations = LocationRepositoryImpl(LocationLocalDataSource(appDatabase));
    items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase));
    speech = FakeSpeechService();
  });

  tearDown(() {
    speech.dispose();
    return appDatabase.close();
  });

  testWidgets('voice fills the name, then the existing save flow stores it', (
    tester,
  ) async {
    await locations.createLocation(name: 'Office');
    await tester.pumpWidget(buildTestApp(appDatabase, speechService: speech));
    await tester.pumpAndSettle();

    await tapAndSettle(tester, find.byTooltip('Add item'));
    expect(find.text('What is it?'), findsOneWidget);

    await tester.tap(find.byTooltip('Start voice input').first);
    await tester.pump();
    speech.emit('HDMI adapter in the office desk drawer', isFinal: true);
    await tester.pump();

    final nameField = tester.widget<TextField>(
      find.widgetWithText(TextField, 'What is it?'),
    );
    expect(
      nameField.controller?.text,
      'HDMI adapter in the office desk drawer',
    );

    await tester.enterText(
      find.widgetWithText(TextField, 'What is it?'),
      'HDMI adapter',
    );
    await tapAndSettle(tester, find.text('Choose a location'));
    await tapAndSettle(tester, find.text('Office'));
    await tapAndSettle(tester, find.text('Store in “Office”'));
    await tapAndSettle(tester, find.text('Save item'));

    expect(find.text('HDMI adapter'), findsOneWidget);
    expect((await items.getAllItems()).single.name, 'HDMI adapter');
  });
}
