import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/labels/data/models/location_label_code.dart';
import 'package:stashly/features/labels/presentation/providers/scan_provider.dart';
import 'package:stashly/features/labels/presentation/scanner/code_scanner.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late LocationRepositoryImpl locations;
  late ScanProvider scan;

  setUp(() {
    appDatabase = createInMemoryAppDatabase();
    locations = LocationRepositoryImpl(LocationLocalDataSource(appDatabase));
    scan = ScanProvider(locations);
  });

  tearDown(() async {
    scan.dispose();
    await appDatabase.close();
  });

  test('a label for an existing location is found', () async {
    final garage = await locations.createLocation(name: 'Garage');

    await scan.handleCode(LocationLabelCode.encode(garage.id));

    expect(scan.status, ScanStatus.found);
    expect(scan.foundLocationId, garage.id);
  });

  test('other QR codes are rejected without a lookup', () async {
    await scan.handleCode('https://example.com');

    expect(scan.status, ScanStatus.notStashlyCode);
    expect(scan.foundLocationId, isNull);
  });

  test('a label for a deleted location reports it missing', () async {
    final box = await locations.createLocation(name: 'Box');
    await locations.deleteLocation(box.id);

    await scan.handleCode(LocationLabelCode.encode(box.id));

    expect(scan.status, ScanStatus.locationMissing);
  });

  test('repeats of a found code are ignored', () async {
    final garage = await locations.createLocation(name: 'Garage');
    final shed = await locations.createLocation(name: 'Shed');
    await scan.handleCode(LocationLabelCode.encode(garage.id));

    await scan.handleCode(LocationLabelCode.encode(shed.id));

    expect(scan.foundLocationId, garage.id);
  });

  test('a rejected code is not re-reported, but a new one is read', () async {
    final garage = await locations.createLocation(name: 'Garage');
    var notifications = 0;
    scan.addListener(() => notifications++);

    await scan.handleCode('hello');
    await scan.handleCode('hello');
    expect(notifications, 1);

    await scan.handleCode(LocationLabelCode.encode(garage.id));
    expect(scan.status, ScanStatus.found);
  });

  test('camera failures are reported and resume starts over', () {
    scan.reportFailure(ScannerFailure.permissionDenied);
    expect(scan.status, ScanStatus.permissionDenied);
    expect(scan.canScan, isFalse);

    scan.resume();
    expect(scan.status, ScanStatus.scanning);
  });
}
