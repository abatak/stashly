import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stashly/core/database/app_database.dart';

/// A fresh, isolated in-memory database. Close it in `tearDown` so the next
/// test starts from an empty database.
///
/// Uses the no-isolate FFI factory so queries also complete inside
/// `testWidgets`' fake async zone.
AppDatabase createInMemoryAppDatabase() {
  sqfliteFfiInit();
  return AppDatabase(
    path: inMemoryDatabasePath,
    databaseFactory: databaseFactoryFfiNoIsolate,
  );
}

/// A clock that advances one minute per call, for predictable timestamps.
DateTime Function() createTestClock() {
  var ticks = 0;
  return () => DateTime.utc(2026, 1, 1).add(Duration(minutes: ticks++));
}
