import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/features/locations/data/datasources/location_local_data_source.dart';
import 'package:stashly/features/locations/data/repositories/location_repository_impl.dart';
import 'package:stashly/features/moving/data/datasources/move_local_data_source.dart';
import 'package:stashly/features/moving/data/models/move.dart';
import 'package:stashly/features/moving/data/repositories/move_repository.dart';
import 'package:stashly/features/moving/data/repositories/move_repository_impl.dart';
import 'package:stashly/features/moving/presentation/providers/move_provider.dart';

import '../../helpers/test_database.dart';

/// The real repository. While [holding], each read of the boxes waits for
/// its own gate in [gates], released one at a time by the test.
class _HeldReads implements MoveRepository {
  _HeldReads(this._inner);

  final MoveRepository _inner;
  final List<Completer<void>> gates = [];
  bool holding = false;

  @override
  Future<List<MoveBox>> getBoxes(String moveId) async {
    final boxes = await _inner.getBoxes(moveId);
    if (holding) {
      final gate = Completer<void>();
      gates.add(gate);
      await gate.future;
    }
    return boxes;
  }

  @override
  Future<List<Move>> getMoves() => _inner.getMoves();
  @override
  Future<Move?> getMove(String moveId) => _inner.getMove(moveId);
  @override
  Future<String> createMove({
    required String name,
    required int boxCount,
    required BoxNamer boxName,
  }) => _inner.createMove(name: name, boxCount: boxCount, boxName: boxName);
  @override
  Future<void> addBoxes(
    String moveId,
    int count, {
    required BoxNamer boxName,
  }) => _inner.addBoxes(moveId, count, boxName: boxName);
  @override
  Future<void> setUnpacked(String boxId, {required bool unpacked}) =>
      _inner.setUnpacked(boxId, unpacked: unpacked);
  @override
  Future<int> removeEmptyUnpackedBoxes(String moveId) =>
      _inner.removeEmptyUnpackedBoxes(moveId);
}

void main() {
  late AppDatabase appDatabase;
  late MoveRepositoryImpl moves;

  String box(int number) => 'Box $number';

  setUp(() {
    appDatabase = createInMemoryAppDatabase();
    moves = MoveRepositoryImpl(MoveLocalDataSource(appDatabase));
  });
  tearDown(() => appDatabase.close());

  test('a box with a place inside does not count as empty', () async {
    final id = await moves.createMove(name: 'Move', boxCount: 1, boxName: box);
    final only = (await moves.getBoxes(id)).single;
    await LocationRepositoryImpl(LocationLocalDataSource(appDatabase))
        .createLocation(name: 'Cables bag', parentId: only.id);
    await moves.setUnpacked(only.id, unpacked: true);

    final provider = MoveProvider(moves, moveId: id);
    await provider.load();

    expect(provider.hasEmptyUnpacked, isFalse);
  });

  test('a reload from an earlier tick does not undo a later one', () async {
    final id = await moves.createMove(name: 'Move', boxCount: 2, boxName: box);
    final held = _HeldReads(moves);
    final provider = MoveProvider(held, moveId: id);
    await provider.load();
    final [first, second] = provider.boxes;

    // The first tick's reload reads the boxes (box 2 still packed), then
    // waits.
    held.holding = true;
    final firstTick = provider.setUnpacked(first, unpacked: true);
    await pumpEventQueue();
    expect(held.gates, hasLength(1));
    // A second tick while that reload is still out.
    final secondTick = provider.setUnpacked(second, unpacked: true);
    await pumpEventQueue();
    expect(provider.boxes[1].isUnpacked, isTrue);

    // The first, older reload finishes: box 2 must stay ticked.
    held.gates.first.complete();
    await firstTick;
    expect(provider.boxes[1].isUnpacked, isTrue);

    held.gates.last.complete();
    await secondTick;
    expect(provider.boxes.every((b) => b.isUnpacked), isTrue);
  });
}
