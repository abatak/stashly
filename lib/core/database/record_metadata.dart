import 'package:uuid/uuid.dart';

typedef Clock = DateTime Function();
typedef IdGenerator = String Function();

/// Current UTC time truncated to milliseconds, the precision stored in SQLite,
/// so entities returned after a write equal the ones read back later.
DateTime systemClock() => DateTime.fromMillisecondsSinceEpoch(
  DateTime.now().millisecondsSinceEpoch,
  isUtc: true,
);

String generateRecordId() => const Uuid().v4();
