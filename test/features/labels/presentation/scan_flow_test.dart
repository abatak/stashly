import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:stashly/app/router/app_routes.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/labels/data/models/location_label_code.dart';
import 'package:stashly/features/labels/presentation/screens/scan_screen.dart';
import 'package:stashly/features/labels/presentation/scanner/code_scanner.dart';
import 'package:stashly/features/labels/presentation/widgets/location_label_card.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';

import '../../../helpers/fake_labels.dart';
import '../../../helpers/test_app.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late LocationRepositoryImpl locations;
  late FakeCodeScanner scanner;
  late RecordingLabelPrinter printer;

  setUp(() {
    appDatabase = createInMemoryAppDatabase();
    locations = LocationRepositoryImpl(LocationLocalDataSource(appDatabase));
    scanner = FakeCodeScanner();
    printer = RecordingLabelPrinter();
  });

  tearDown(() => appDatabase.close());

  Future<void> openScanner(WidgetTester tester) async {
    await tester.pumpWidget(
      buildTestApp(appDatabase, codeScanner: scanner, labelPrinter: printer),
    );
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.bySemanticsLabel('Scan label'));
    expect(find.byType(ScanScreen), findsOneWidget);
  }

  testWidgets('scanning a label opens its location; Back returns home', (
    tester,
  ) async {
    final garage = await locations.createLocation(name: 'Garage');
    final shelf = await locations.createLocation(
      name: 'Shelf',
      parentId: garage.id,
    );
    await openScanner(tester);
    expect(find.text('Point the camera at a Stashly QR label'), findsOneWidget);

    scanner.scan(LocationLabelCode.encode(shelf.id));
    await tester.pumpAndSettle();

    expect(find.byType(ScanScreen), findsNothing);
    expect(find.text('Shelf'), findsWidgets);

    await tapAndSettle(tester, find.byType(BackButton));
    expect(findLocationNamed('Garage'), findsOneWidget);
  });

  testWidgets('a label link replaces the location already on screen', (
    tester,
  ) async {
    final garage = await locations.createLocation(name: 'Garage');
    final attic = await locations.createLocation(name: 'Attic');
    await tester.pumpWidget(buildTestApp(appDatabase));
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));

    // Deep links arrive as `go`, which reuses the page slot.
    router.go(AppRoutes.locationPath(garage.id));
    await tester.pumpAndSettle();
    router.go(AppRoutes.locationPath(attic.id));
    await tester.pumpAndSettle();

    expect(find.text('Nothing inside “Attic” yet'), findsOneWidget);
  });

  testWidgets('other QR codes and deleted locations explain themselves', (
    tester,
  ) async {
    final box = await locations.createLocation(name: 'Box');
    await locations.deleteLocation(box.id);
    await openScanner(tester);

    scanner.scan('https://example.com/promo');
    await tester.pumpAndSettle();
    expect(find.text('Not a Stashly label'), findsOneWidget);

    scanner.scan(LocationLabelCode.encode(box.id));
    await tester.pumpAndSettle();
    expect(find.text('This location no longer exists'), findsOneWidget);
    expect(find.byType(ScanScreen), findsOneWidget);
  });

  testWidgets('denied camera offers Settings', (tester) async {
    await openScanner(tester);

    scanner.fail(ScannerFailure.permissionDenied);
    await tester.pumpAndSettle();

    expect(find.text('Camera access needed'), findsOneWidget);
    await tapAndSettle(tester, find.text('Open Settings'));
    expect(scanner.settingsOpened, 1);
  });

  testWidgets('flashlight button toggles the torch', (tester) async {
    await openScanner(tester);

    await tapAndSettle(tester, find.byTooltip('Flashlight'));

    expect(scanner.torchToggles, 1);
  });

  testWidgets('a location prints and shares its QR label', (tester) async {
    final garage = await locations.createLocation(name: 'Garage');
    await locations.createLocation(name: 'Blue box', parentId: garage.id);
    await tester.pumpWidget(
      buildTestApp(appDatabase, codeScanner: scanner, labelPrinter: printer),
    );
    await tester.pumpAndSettle();
    await openLocationsTab(tester);
    await tapAndSettle(tester, findLocationNamed('Garage'));
    await tapAndSettle(tester, find.text('Blue box'));

    await tapAndSettle(tester, find.byTooltip('QR label'));
    expect(find.byType(LocationLabelCard), findsOneWidget);
    expect(find.text('Garage'), findsWidgets);

    // Rendering the label to an image needs real async work.
    await tester.runAsync(() async {
      await tester.tap(find.text('Print'));
      await tester.pump();
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Share PDF'));
      await tester.pump();
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();

    expect(printer.printed.single.title, 'Blue box');
    expect(printer.printed.single.pngBytes, isNotEmpty);
    expect(printer.shared, hasLength(1));
  });
}
