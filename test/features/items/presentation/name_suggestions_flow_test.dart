import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';

import '../../../helpers/fake_photos.dart';
import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;

  setUp(() => appDatabase = createInMemoryAppDatabase());
  tearDown(() => appDatabase.close());

  testWidgets('a picked photo suggests a name that fills in with a tap', (
    tester,
  ) async {
    final office = await LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
    ).createLocation(name: 'Office');
    final picker = FakePhotoPicker()..enqueue('/picked/shoe.jpg');
    final labeler = FakePhotoLabeler(['Shoe', 'Boot']);
    await tester.pumpWidget(
      buildTestApp(appDatabase, photoPicker: picker, photoLabeler: labeler),
    );
    await tester.pumpAndSettle();
    await openQuickAdd(tester);

    // Nothing to suggest before there is a photo.
    expect(find.text('Looks like:'), findsNothing);

    await tapAndSettle(tester, find.text('Add photo'));
    await tapAndSettle(tester, find.text('Choose from gallery'));
    expect(labeler.labelled, ['/picked/shoe.jpg']);
    expect(find.text('Looks like:'), findsOneWidget);

    await tapAndSettle(tester, find.widgetWithText(ActionChip, 'Boot'));
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).first)
          .controller
          .text,
      'Boot',
    );

    // Removing the photo removes its suggestions.
    await tapAndSettle(tester, find.byTooltip('Remove photo'));
    expect(find.text('Looks like:'), findsNothing);

    // The suggestion became the saved name.
    await tapAndSettle(tester, find.text('Choose a location'));
    await tapAndSettle(tester, find.text('Office'));
    await tapAndSettle(tester, find.text('Store in “Office”'));
    await tapAndSettle(tester, find.text('Save item'));
    final saved = await ItemRepositoryImpl(ItemLocalDataSource(appDatabase))
        .getItemsByLocation(office.id);
    expect(saved.single.name, 'Boot');
  });

  testWidgets('no suggestions shows nothing extra', (tester) async {
    final picker = FakePhotoPicker()..enqueue('/picked/blur.jpg');
    await tester.pumpWidget(buildTestApp(appDatabase, photoPicker: picker));
    await tester.pumpAndSettle();
    await openQuickAdd(tester);

    await tapAndSettle(tester, find.text('Add photo'));
    await tapAndSettle(tester, find.text('Choose from gallery'));

    expect(find.text('Photo added'), findsOneWidget);
    expect(find.text('Looks like:'), findsNothing);
  });
}
