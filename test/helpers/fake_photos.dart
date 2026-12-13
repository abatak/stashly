import 'dart:io';

import 'package:stashly/core/errors/failures.dart';
import 'package:stashly/features/items/data/datasources/item_photo_local_data_source.dart';
import 'package:stashly/features/items/data/datasources/photo_labeler.dart';
import 'package:stashly/features/items/data/datasources/photo_picker.dart';

/// Returns queued results instead of opening the camera or gallery.
/// With nothing queued it behaves as if the user cancelled.
class FakePhotoPicker implements PhotoPicker {
  final List<Object?> _results = [];
  final List<PhotoSource> requests = [];

  /// Queues a picked file path, null for a cancellation, or a [Failure].
  void enqueue(Object? result) => _results.add(result);

  @override
  Future<String?> pickPhoto(PhotoSource source) async {
    requests.add(source);
    final result = _results.isEmpty ? null : _results.removeAt(0);
    if (result is Failure) throw result;
    return result as String?;
  }
}

/// Keeps "photo files" in memory. Widget tests use it because real file
/// I/O does not complete inside `testWidgets`' fake async zone.
class InMemoryItemPhotoDataSource implements ItemPhotoLocalDataSource {
  final Set<String> files = {};
  var _counter = 0;

  /// When set, the next [save] fails like a full disk would.
  bool failNextSave = false;

  @override
  Future<String> save(String itemId, String sourcePath) async {
    if (failNextSave) {
      failNextSave = false;
      throw const FileSystemException('No space left');
    }
    final reference = 'items/$itemId/photo-${_counter++}.jpg';
    files.add(reference);
    return reference;
  }

  @override
  Future<String?> resolve(String reference) async =>
      files.contains(reference) ? '/photos/$reference' : null;

  @override
  Future<void> delete(String reference) async => files.remove(reference);

  @override
  Future<void> deleteAllForItem(String itemId) async =>
      files.removeWhere((reference) => reference.startsWith('items/$itemId/'));

  @override
  Future<void> deleteFoldersExcept(Set<String> itemIds) async => files
      .removeWhere((reference) => !itemIds.contains(reference.split('/')[1]));
}

/// Suggests fixed names, or none.
class FakePhotoLabeler implements PhotoLabeler {
  FakePhotoLabeler([this.names = const []]);

  List<String> names;
  final labelled = <String>[];

  @override
  Future<List<String>> suggestNames(String imagePath) async {
    labelled.add(imagePath);
    return names;
  }
}
