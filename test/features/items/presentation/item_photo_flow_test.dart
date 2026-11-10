import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/error/failures.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/presentation/widgets/item_photo_section.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/search/presentation/providers/search_provider.dart';

import '../../../helpers/fake_photos.dart';
import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late LocationRepositoryImpl locations;
  late ItemRepositoryImpl items;
  late FakePhotoPicker picker;
  late InMemoryItemPhotoDataSource photos;

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    locations = LocationRepositoryImpl(LocationLocalDataSource(appDatabase));
    picker = FakePhotoPicker();
    photos = InMemoryItemPhotoDataSource();
    items = ItemRepositoryImpl(
      ItemLocalDataSource(appDatabase),
      photoDataSource: photos,
    );
    final office = await locations.createLocation(name: 'Office');
    await items.createItem(name: 'HDMI Adapter', locationId: office.id);
  });

  tearDown(() => appDatabase.close());

  Widget app() =>
      buildTestApp(appDatabase, photoPicker: picker, photoDataSource: photos);

  Future<void> goBack(WidgetTester tester) =>
      tapAndSettle(tester, find.byType(BackButton));

  Future<void> openAdapter(WidgetTester tester) async {
    await tapAndSettle(tester, findLocationNamed('Office'));
    await tapAndSettle(tester, find.text('HDMI Adapter'));
  }

  final photo = find.byKey(ItemPhotoSection.photoKey);

  testWidgets('add, keep, change and remove a photo', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await openAdapter(tester);

    // No photo yet; the rest of the screen works as before.
    expect(find.text('Add photo'), findsOneWidget);
    expect(find.text('Location'), findsOneWidget);
    expect(photo, findsNothing);

    // Add one from the gallery.
    picker.enqueue('/picked/first.jpg');
    await tapAndSettle(tester, find.text('Add photo'));
    await tapAndSettle(tester, find.text('Choose from gallery'));

    expect(photo, findsOneWidget);
    expect(find.text('Change photo'), findsOneWidget);
    expect(find.text('Remove photo'), findsOneWidget);
    expect(photos.files, hasLength(1));

    // Still there after closing and reopening the item.
    await goBack(tester);
    await tapAndSettle(tester, find.text('HDMI Adapter'));
    expect(photo, findsOneWidget);

    // Change it; the old file is replaced.
    final firstPhoto = photos.files.single;
    picker.enqueue('/picked/second.jpg');
    await tapAndSettle(tester, find.text('Change photo'));
    await tapAndSettle(tester, find.text('Take photo'));

    expect(photo, findsOneWidget);
    expect(photos.files.single, isNot(firstPhoto));

    // Remove it after confirming.
    await tapAndSettle(tester, find.text('Remove photo'));
    expect(find.text('Remove photo?'), findsOneWidget);
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Remove'));

    expect(find.text('Photo removed.'), findsOneWidget);
    expect(photo, findsNothing);
    expect(find.text('Add photo'), findsOneWidget);
    expect(photos.files, isEmpty);
  });

  testWidgets('cancelling or a denied camera leaves the item unchanged', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await openAdapter(tester);

    picker.enqueue(null);
    await tapAndSettle(tester, find.text('Add photo'));
    await tapAndSettle(tester, find.text('Take photo'));
    expect(find.text('Add photo'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    const denied = PermissionFailure('Camera access is required.');
    picker.enqueue(denied);
    await tapAndSettle(tester, find.text('Add photo'));
    await tapAndSettle(tester, find.text('Take photo'));
    expect(find.text(denied.message), findsOneWidget);
    expect(find.text('Add photo'), findsOneWidget);
  });

  testWidgets('offers to fix a photo whose file is missing', (tester) async {
    final adapter = (await items.getAllItems()).single;
    await items.setItemPhoto(adapter.id, sourcePath: '/picked/lost.jpg');
    photos.files.clear();

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await openAdapter(tester);

    expect(find.text('Photo not found'), findsOneWidget);
    await tapAndSettle(tester, find.text('Remove photo'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Remove'));

    expect(find.text('Add photo'), findsOneWidget);
    expect((await items.getItemById(adapter.id))!.photoPath, isNull);
  });

  testWidgets('an item opened from search shows its photo', (tester) async {
    final adapter = (await items.getAllItems()).single;
    await items.setItemPhoto(adapter.id, sourcePath: '/picked/photo.jpg');

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.byTooltip('Search items'));
    await tester.enterText(find.byType(TextField), 'hdmi');
    await tester.pump(SearchProvider.defaultDebounce);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('HDMI Adapter'));

    expect(photo, findsOneWidget);
    expect(find.text('Change photo'), findsOneWidget);
  });
}
