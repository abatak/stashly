import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/errors/failures.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/moving/data/datasources/move_local_data_source.dart';
import 'package:stashly/features/moving/data/repositories/move_repository_impl.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase appDatabase;
  late MoveRepositoryImpl moves;
  late LocationRepositoryImpl locations;

  String box(int number) => 'Box $number';

  setUp(() {
    appDatabase = createInMemoryAppDatabase();
    moves = MoveRepositoryImpl(MoveLocalDataSource(appDatabase));
    locations = LocationRepositoryImpl(LocationLocalDataSource(appDatabase));
  });
  tearDown(() => appDatabase.close());

  Future<void> addItem(String locationId, {bool trashed = false}) async {
    final db = await appDatabase.database;
    await db.insert('items', {
      'id': 'item-$locationId-${DateTime.now().microsecondsSinceEpoch}',
      'name': 'Thing',
      'location_id': locationId,
      'created_at': 0,
      'updated_at': 0,
      'deleted_at': trashed ? 1 : null,
    });
  }

  test('a move is a top-level place with numbered boxes inside', () async {
    final id = await moves.createMove(
      name: '  New flat ',
      boxCount: 3,
      boxName: box,
    );

    final move = (await moves.getMove(id))!;
    expect(move.name, 'New flat');
    expect(move.boxCount, 3);
    expect(move.unpackedCount, 0);
    expect(move.isDone, isFalse);

    final boxes = await moves.getBoxes(id);
    expect(boxes.map((b) => b.name), ['Box 1', 'Box 2', 'Box 3']);
    expect(boxes.map((b) => b.number), [1, 2, 3]);
    // Ordinary places: they show in Places and can hold items.
    final children = await locations.getChildLocations(id);
    expect(children, hasLength(3));
    expect((await locations.getChildLocations(null)).single.id, id);
  });

  test('new boxes continue the numbering', () async {
    final id = await moves.createMove(name: 'Move', boxCount: 2, boxName: box);
    await moves.addBoxes(id, 3, boxName: box);

    final boxes = await moves.getBoxes(id);
    expect(boxes.map((b) => b.number), [1, 2, 3, 4, 5]);
    expect(boxes.last.name, 'Box 5');
  });

  test('new boxes skip names already used in the move', () async {
    final id = await moves.createMove(name: 'Move', boxCount: 3, boxName: box);
    await locations.createLocation(name: 'Box 4', parentId: id);

    await moves.addBoxes(id, 2, boxName: box);

    final boxes = await moves.getBoxes(id);
    expect(boxes.map((b) => b.number), [1, 2, 3, 4, 5]);
    expect(boxes.map((b) => b.name).skip(3), ['Box 4 (2)', 'Box 5']);
  });

  test('a box with a place inside is not empty', () async {
    final id = await moves.createMove(name: 'Move', boxCount: 2, boxName: box);
    final boxes = await moves.getBoxes(id);
    await locations.createLocation(name: 'Cables bag', parentId: boxes[0].id);

    final reloaded = await moves.getBoxes(id);
    expect(reloaded[0].hasPlaces, isTrue);
    expect(reloaded[0].isEmpty, isFalse);
    expect(reloaded[1].isEmpty, isTrue);
  });

  test('counts items and unpacked boxes; done when all are unpacked', () async {
    final id = await moves.createMove(name: 'Move', boxCount: 2, boxName: box);
    final boxes = await moves.getBoxes(id);
    await addItem(boxes.first.id);
    await addItem(boxes.first.id);
    await addItem(boxes.first.id, trashed: true);

    await moves.setUnpacked(boxes.first.id, unpacked: true);
    var move = (await moves.getMove(id))!;
    expect(move.itemCount, 2);
    expect(move.unpackedCount, 1);
    expect((await moves.getBoxes(id)).first.itemCount, 2);
    expect((await moves.getBoxes(id)).first.isUnpacked, isTrue);

    await moves.setUnpacked(boxes.last.id, unpacked: true);
    move = (await moves.getMove(id))!;
    expect(move.isDone, isTrue);

    await moves.setUnpacked(boxes.last.id, unpacked: false);
    expect((await moves.getMove(id))!.isDone, isFalse);
  });

  test('cleaning up removes only empty unpacked boxes', () async {
    final id = await moves.createMove(name: 'Move', boxCount: 3, boxName: box);
    final boxes = await moves.getBoxes(id);
    // Box 1: unpacked and empty apart from a trashed item. Box 2: unpacked
    // but still holds something. Box 3: not unpacked yet.
    await addItem(boxes[0].id, trashed: true);
    await addItem(boxes[1].id);
    await moves.setUnpacked(boxes[0].id, unpacked: true);
    await moves.setUnpacked(boxes[1].id, unpacked: true);

    expect(await moves.removeEmptyUnpackedBoxes(id), 1);
    expect((await moves.getBoxes(id)).map((b) => b.number), [2, 3]);
    expect(await moves.getMove(id), isNotNull);
  });

  test('the move goes away with its last box', () async {
    final id = await moves.createMove(name: 'Move', boxCount: 1, boxName: box);
    final only = (await moves.getBoxes(id)).single;
    await moves.setUnpacked(only.id, unpacked: true);

    expect(await moves.removeEmptyUnpackedBoxes(id), 1);
    expect(await moves.getMove(id), isNull);
    expect(await locations.getChildLocations(null), isEmpty);
  });

  test('lists moves newest first and leaves ordinary places out', () async {
    var now = DateTime.utc(2026, 11, 1);
    final timed = MoveRepositoryImpl(
      MoveLocalDataSource(appDatabase),
      clock: () => now,
    );
    await locations.createLocation(name: 'Kitchen');
    await timed.createMove(name: 'First', boxCount: 1, boxName: box);
    now = DateTime.utc(2026, 11, 2);
    await timed.createMove(name: 'Second', boxCount: 1, boxName: box);

    expect((await timed.getMoves()).map((m) => m.name), ['Second', 'First']);
  });

  test('rejects an empty name, bad counts and duplicate names', () async {
    expect(
      () => moves.createMove(name: ' ', boxCount: 1, boxName: box),
      throwsA(isA<ValidationFailure>()),
    );
    expect(
      () => moves.createMove(name: 'Move', boxCount: 0, boxName: box),
      throwsA(isA<ValidationFailure>()),
    );
    expect(
      () => moves.createMove(name: 'Move', boxCount: 101, boxName: box),
      throwsA(isA<ValidationFailure>()),
    );
    await locations.createLocation(name: 'Garage');
    await expectLater(
      moves.createMove(name: 'garage', boxCount: 1, boxName: box),
      throwsA(
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'A location with this name already exists here.',
        ),
      ),
    );
  });

  test('a move holds at most 300 boxes', () async {
    final id = await moves.createMove(
      name: 'Big move',
      boxCount: 100,
      boxName: box,
    );
    await moves.addBoxes(id, 100, boxName: box);
    await moves.addBoxes(id, 100, boxName: box);

    await expectLater(
      moves.addBoxes(id, 1, boxName: box),
      throwsA(isA<ValidationFailure>()),
    );
    expect((await moves.getMove(id))!.boxCount, 300);
  });

  test('unknown moves and boxes are reported', () async {
    expect(await moves.getMove('nope'), isNull);
    await expectLater(
      moves.addBoxes('nope', 1, boxName: box),
      throwsA(isA<NotFoundFailure>()),
    );
    await expectLater(
      moves.setUnpacked('nope', unpacked: true),
      throwsA(isA<NotFoundFailure>()),
    );
  });
}
