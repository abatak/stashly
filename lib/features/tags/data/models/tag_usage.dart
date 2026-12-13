import 'tag.dart';

/// A tag and how many items (not in the trash) carry it.
class TagUsage {
  const TagUsage({required this.tag, required this.itemCount});

  final Tag tag;
  final int itemCount;
}
