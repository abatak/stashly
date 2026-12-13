import '../models/move.dart';

/// Names a new box from its number, for example "Box 3" in the app's
/// language.
typedef BoxNamer = String Function(int number);

/// Moves and their boxes.
///
/// Methods throw a failure (validation, not found or database) when the
/// operation cannot be completed.
abstract interface class MoveRepository {
  /// The most boxes added in one go.
  static const int maxBoxesPerAdd = 100;

  /// The most boxes one move can hold.
  static const int maxBoxes = 300;

  /// Every move, newest first.
  Future<List<Move>> getMoves();

  /// The move, or null when it does not exist.
  Future<Move?> getMove(String moveId);

  /// Creates a move named [name] holding [boxCount] numbered boxes.
  /// Returns the new move's id.
  Future<String> createMove({
    required String name,
    required int boxCount,
    required BoxNamer boxName,
  });

  /// Adds [count] boxes numbered after the move's last box.
  Future<void> addBoxes(String moveId, int count, {required BoxNamer boxName});

  /// The move's boxes by number.
  Future<List<MoveBox>> getBoxes(String moveId);

  Future<void> setUnpacked(String boxId, {required bool unpacked});

  /// Deletes unpacked boxes that are empty, and the move itself once it has
  /// no boxes left. Returns how many boxes were removed.
  Future<int> removeEmptyUnpackedBoxes(String moveId);
}
