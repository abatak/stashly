import '../../data/models/item.dart';
import '../../data/repositories/item_photo_repository.dart';

/// Device files of the cover photos of [items], keyed by item id, for list
/// thumbnails. Missing files are left out; without a repository (some
/// tests) there are no thumbnails.
Future<Map<String, String>> loadCoverPhotoFiles(
  ItemPhotoRepository? photos,
  Iterable<Item> items,
) async {
  if (photos == null) return const {};
  final covers = {for (final item in items) item.id: ?item.photoPath};
  if (covers.isEmpty) return const {};
  final files = await photos.findPhotoFiles(covers.values.toSet());
  return {
    for (final MapEntry(key: id, value: path) in covers.entries)
      id: ?files[path],
  };
}
