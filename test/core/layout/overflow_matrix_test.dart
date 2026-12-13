import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/features/moving/data/datasources/move_local_data_source.dart';
import 'package:stashly/features/moving/data/repositories/move_repository_impl.dart';
import 'package:go_router/go_router.dart';
import 'package:stashly/app/router/app_routes.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/items/data/datasources/item_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_event_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/item_gallery_local_data_source.dart';
import 'package:stashly/features/items/data/repositories/item_photo_repository_impl.dart';
import 'package:stashly/features/items/data/repositories/item_repository_impl.dart';
import 'package:stashly/features/items/data/repositories/item_status_repository_impl.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/locations/presentation/widgets/location_choice_field.dart';
import 'package:stashly/features/settings/data/models/locale_preference.dart';
import 'package:stashly/features/tags/data/datasources/tag_local_data_source.dart';
import 'package:stashly/features/tags/data/repositories/tag_repository_impl.dart';

import '../../helpers/fake_labels.dart';
import '../../helpers/fake_photos.dart';
import '../../helpers/test_app.dart';
import '../../helpers/test_database.dart';

/// A device shape the app must lay out on without any RenderFlex overflow.
class _Device {
  const _Device(this.name, this.size, this.padding, this.keyboard);

  final String name;
  final Size size;
  final FakeViewPadding padding;

  /// Height of the on-screen keyboard in this orientation.
  final double keyboard;
}

const _devices = [
  _Device('small', Size(320, 568), FakeViewPadding(top: 20), 260),
  _Device('phone', Size(390, 844), FakeViewPadding(top: 47, bottom: 34), 300),
  _Device(
    'landscape',
    Size(844, 390),
    FakeViewPadding(left: 47, right: 47, bottom: 21),
    170,
  ),
  _Device('tablet', Size(820, 1180), FakeViewPadding(top: 24, bottom: 20), 320),
];

const _textScales = [1.0, 1.5, 2.0];

final _lastErrors = <FlutterErrorDetails>[];

const _locales = [
  LocalePreference.en,
  LocalePreference.de,
  LocalePreference.fr,
  LocalePreference.hr,
  LocalePreference.ru,
  LocalePreference.ja,
];

void main() {
  late AppDatabase appDatabase;
  late String shelfId;
  late String itemId;
  late String ladderId;
  late String garageId;
  late String moveId;

  setUp(() async {
    appDatabase = createInMemoryAppDatabase();
    final locations = LocationRepositoryImpl(
      LocationLocalDataSource(appDatabase),
    );
    final items = ItemRepositoryImpl(ItemLocalDataSource(appDatabase));
    final tags = TagRepositoryImpl(TagLocalDataSource(appDatabase));

    final garage = await locations.createLocation(
      name: 'Garage and workshop behind the house',
    );
    final shelf = await locations.createLocation(
      name: 'Top metal shelf next to the window',
      parentId: garage.id,
    );
    await locations.createLocation(name: 'Blue box', parentId: shelf.id);
    final item = await items.createItem(
      name: 'Cordless drill with spare batteries and charger',
      locationId: shelf.id,
      notes: 'Batteries charged in spring. Bits are in the small red case.',
    );
    await tags.setItemTags(item.id, ['tools', 'electric', 'borrowed']);
    final broken = await items.createItem(
      name: 'Old umbrella with a broken handle from the summer holiday',
      locationId: shelf.id,
    );
    await items.trashItem(broken.id);
    await ItemStatusRepositoryImpl(
      ItemLocalDataSource(appDatabase),
      ItemEventLocalDataSource(appDatabase),
    ).lendItem(
      item.id,
      to: 'Maximilian from the apartment upstairs',
      until: DateTime.utc(2026, 2, 1),
    );
    final seededPhotos = ItemPhotoRepositoryImpl(
      ItemGalleryLocalDataSource(appDatabase),
      InMemoryItemPhotoDataSource(),
    );
    for (final name in ['front.jpg', 'side.jpg']) {
      await seededPhotos.addItemPhoto(item.id, sourcePath: '/picked/$name');
    }
    ladderId = (await items.createItem(
      name: 'Folding ladder',
      locationId: shelf.id,
    )).id;
    final moves = MoveRepositoryImpl(MoveLocalDataSource(appDatabase));
    moveId = await moves.createMove(
      name: 'Moving to the new apartment on the other side of the city',
      boxCount: 12,
      boxName: (n) => 'Kitchen things and fragile glasses, box $n',
    );
    await moves.setUnpacked(
      (await moves.getBoxes(moveId)).first.id,
      unpacked: true,
    );
    shelfId = shelf.id;
    garageId = garage.id;
    itemId = item.id;
  });

  tearDown(() => appDatabase.close());

  Future<void> configure(
    WidgetTester tester,
    _Device device,
    double textScale,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = device.size
      ..padding = device.padding
      ..viewPadding = device.padding;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    final reportError = FlutterError.onError;
    FlutterError.onError = (details) {
      _lastErrors.add(details);
      reportError?.call(details);
    };
    addTearDown(() => FlutterError.onError = reportError);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }

  void setKeyboard(WidgetTester tester, double height) {
    tester.view.viewInsets = FakeViewPadding(bottom: height);
  }

  Future<void> go(WidgetTester tester, String path) async {
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(path);
    await tester.pumpAndSettle();
  }

  void expectNoOverflow(WidgetTester tester, String reason) {
    final error = tester.takeException();
    if (error == null) return;
    // Name the widget that overflowed, not only the overflow amount.
    final source = _lastErrors.isEmpty
        ? '$error'
        : _lastErrors.last
              .toString()
              .split('\n')
              .where((line) {
                return line.contains('overflowed') ||
                    line.contains('error-causing') ||
                    line.contains('lib/');
              })
              .join('\n');
    fail('$reason\n$source');
  }

  setUp(() {
    _lastErrors.clear();
  });

  for (final device in _devices) {
    for (final scale in _textScales) {
      testWidgets('no overflow on ${device.name} at ${scale}x text', (
        tester,
      ) async {
        await configure(tester, device, scale);

        for (final locale in _locales) {
          // First launch: all three onboarding pages.
          await tester.pumpWidget(
            buildTestApp(
              appDatabase,
              localeSettingsRepository: InMemoryLocaleSettingsRepository(
                locale,
              ),
              onboardingRepository: InMemoryOnboardingRepository(
                completed: false,
              ),
              key: UniqueKey(),
            ),
          );
          await tester.pumpAndSettle();
          for (var page = 1; page <= 3; page++) {
            expectNoOverflow(
              tester,
              '${locale.name} ${device.name} ${scale}x onboarding $page',
            );
            if (page < 3) {
              await tester.tap(find.byType(FilledButton));
              await tester.pumpAndSettle();
            }
          }

          final scanner = FakeCodeScanner();
          await tester.pumpWidget(
            buildTestApp(
              appDatabase,
              localeSettingsRepository: InMemoryLocaleSettingsRepository(
                locale,
              ),
              codeScanner: scanner,
              key: UniqueKey(),
            ),
          );
          await tester.pumpAndSettle();
          final tag = '${locale.name} ${device.name} ${scale}x';
          expectNoOverflow(tester, '$tag home');

          // Home scrolled to its end: places and recent items.
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -2000),
          );
          await tester.pumpAndSettle();
          expectNoOverflow(tester, '$tag home scrolled');

          final routes = <String, String>{
            'location': AppRoutes.locationPath(shelfId),
            'garage with sub-locations': AppRoutes.locationPath(garageId),
            'photo search': AppRoutes.search,
            'item details': AppRoutes.itemPath(itemId),
            'edit item': AppRoutes.editItemPath(itemId),
            'new item': AppRoutes.newItemPath(locationId: shelfId),
            'quick add': Uri(
              path: AppRoutes.quickAdd,
              queryParameters: {'locationId': shelfId},
            ).toString(),
            'locations tab': AppRoutes.locations,
            'history': AppRoutes.history,
            'missing search': AppRoutes.searchPath(status: 'missing'),
            'settings': AppRoutes.settings,
            'trash': AppRoutes.trash,
            'backup': AppRoutes.backup,
            'lent search': AppRoutes.searchPath(status: 'lent'),
            'language': AppRoutes.language,
            'tour again': AppRoutes.tour,
            'moving mode': AppRoutes.moving,
            'move': AppRoutes.movePath(moveId),
            'missing item': AppRoutes.itemPath('missing'),
            'missing location': AppRoutes.locationPath('missing'),
          };
          for (final entry in routes.entries) {
            await go(tester, entry.value);
            expectNoOverflow(tester, '$tag ${entry.key}');
          }

          // Lend sheet, with the keyboard up for the name.
          await go(tester, AppRoutes.itemPath(ladderId));
          final lend = find.widgetWithIcon(TextButton, Icons.outbox_outlined);
          await tester.ensureVisible(lend);
          await tester.pumpAndSettle();
          await tester.tap(lend);
          await tester.pumpAndSettle();
          expect(find.byType(BottomSheet), findsOneWidget, reason: tag);
          expectNoOverflow(tester, '$tag lend sheet');
          setKeyboard(tester, device.keyboard);
          await tester.pumpAndSettle();
          expectNoOverflow(tester, '$tag lend sheet with keyboard');
          tester.view.resetViewInsets();
          await tester.pumpAndSettle();

          // QR label sheet for a location.
          await go(tester, AppRoutes.locationPath(shelfId));
          await tester.tap(find.byIcon(Icons.qr_code_2));
          await tester.pumpAndSettle();
          expectNoOverflow(tester, '$tag QR label sheet');

          // Scanner, then with a rejected code explained.
          await go(tester, AppRoutes.scan);
          expectNoOverflow(tester, '$tag scanner');
          scanner.scan('https://example.com');
          await tester.pumpAndSettle();
          expectNoOverflow(tester, '$tag scanner rejected code');

          // Search opens with the keyboard up.
          setKeyboard(tester, device.keyboard);
          await go(tester, AppRoutes.search);
          expectNoOverflow(tester, '$tag search with keyboard');
          await tester.enterText(find.byType(TextField).first, 'zzz');
          await tester.pumpAndSettle();
          expectNoOverflow(tester, '$tag search no results');
          tester.view.resetViewInsets();

          // Location picker sheet, then with the keyboard up for filtering.
          await go(tester, AppRoutes.quickAdd);
          await tester.ensureVisible(find.byType(LocationChoiceField));
          await tester.tap(find.byType(LocationChoiceField));
          await tester.pumpAndSettle();
          expectNoOverflow(tester, '$tag location picker');
          setKeyboard(tester, device.keyboard);
          await tester.pumpAndSettle();
          expectNoOverflow(tester, '$tag location picker with keyboard');
          final confirm = find.descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(FilledButton),
          );
          expect(
            tester.getRect(confirm).bottom,
            lessThanOrEqualTo(device.size.height - device.keyboard),
            reason: '$tag picker button hidden by keyboard',
          );
          tester.view.resetViewInsets();
          await tester.pumpAndSettle();
        }
      });
    }
  }

  for (final device in _devices) {
    testWidgets('no overflow in empty states on ${device.name}', (
      tester,
    ) async {
      final empty = createInMemoryAppDatabase();
      addTearDown(empty.close);
      for (final scale in _textScales) {
        await configure(tester, device, scale);
        for (final locale in _locales) {
          await tester.pumpWidget(
            buildTestApp(
              empty,
              localeSettingsRepository: InMemoryLocaleSettingsRepository(
                locale,
              ),
              key: UniqueKey(),
            ),
          );
          await tester.pumpAndSettle();
          final tag = '${locale.name} ${device.name} ${scale}x empty';
          expectNoOverflow(tester, '$tag home');
          for (final entry in {
            'places': AppRoutes.locations,
            'search': AppRoutes.search,
            'history': AppRoutes.history,
            'moving mode': AppRoutes.moving,
          }.entries) {
            await go(tester, entry.value);
            expectNoOverflow(tester, '$tag ${entry.key}');
          }
          // The Places tab scrolled down to the room templates.
          await go(tester, AppRoutes.locations);
          await tester.drag(
            find.byType(Scrollable).last,
            const Offset(0, -2000),
          );
          await tester.pumpAndSettle();
          expectNoOverflow(tester, '$tag room templates');
        }
      }
    });
  }
}
