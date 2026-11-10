import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:stashly/features/items/data/datasources/item_photo_local_data_source.dart';

void main() {
  late Directory documents;
  late Directory pickerCache;
  late ItemPhotoLocalDataSource photos;

  setUp(() async {
    documents = await Directory.systemTemp.createTemp('stashly_docs_');
    pickerCache = await Directory.systemTemp.createTemp('stashly_picked_');
    var ids = 0;
    photos = ItemPhotoLocalDataSource(
      baseDirectory: () async => documents,
      generateId: () => 'photo-${ids++}',
    );
  });

  tearDown(() async {
    await documents.delete(recursive: true);
    await pickerCache.delete(recursive: true);
  });

  Future<String> pickedFile(
    String name, [
    List<int> bytes = const [1, 2],
  ]) async {
    final file = File(p.join(pickerCache.path, name));
    await file.writeAsBytes(bytes);
    return file.path;
  }

  test('copies the image into the item folder, creating folders', () async {
    final source = await pickedFile('IMG_0001.JPG', [7, 8, 9]);

    final reference = await photos.save('item-1', source);

    expect(reference, 'items/item-1/photo-0.jpg');
    final stored = File(
      p.join(documents.path, 'stashly', 'items', 'item-1', 'photo-0.jpg'),
    );
    expect(await stored.readAsBytes(), [7, 8, 9]);
    expect(await File(source).exists(), isTrue);
  });

  test('keeps the copy when the original file disappears', () async {
    final source = await pickedFile('picked.jpg');
    final reference = await photos.save('item-1', source);

    await File(source).delete();

    expect(await photos.resolve(reference), isNotNull);
  });

  test('gives every saved photo its own name', () async {
    final source = await pickedFile('same-name.png');

    final first = await photos.save('item-1', source);
    final second = await photos.save('item-1', source);

    expect(first, isNot(second));
    expect(second, endsWith('.png'));
  });

  test('rejects missing, empty and non-image files', () async {
    final empty = await pickedFile('empty.jpg', []);
    final text = await pickedFile('notes.txt');

    for (final source in [p.join(pickerCache.path, 'gone.jpg'), empty, text]) {
      await expectLater(
        photos.save('item-1', source),
        throwsA(isA<InvalidPhotoException>()),
      );
    }
    expect(
      await Directory(p.join(documents.path, 'stashly')).exists(),
      isFalse,
    );
  });

  test('resolves a stored photo and reports a missing one', () async {
    final reference = await photos.save('item-1', await pickedFile('a.jpg'));

    expect(
      await photos.resolve(reference),
      p.join(documents.path, 'stashly', 'items', 'item-1', 'photo-0.jpg'),
    );
    expect(await photos.resolve('items/item-1/missing.jpg'), isNull);
  });

  test('deletes a photo and tolerates one that is already gone', () async {
    final reference = await photos.save('item-1', await pickedFile('a.jpg'));

    await photos.delete(reference);
    await photos.delete(reference);

    expect(await photos.resolve(reference), isNull);
  });

  test('deletes every photo of one item only', () async {
    final first = await photos.save('item-1', await pickedFile('a.jpg'));
    final other = await photos.save('item-2', await pickedFile('b.jpg'));

    await photos.deleteAllForItem('item-1');
    await photos.deleteAllForItem('never-had-photos');

    expect(await photos.resolve(first), isNull);
    expect(await photos.resolve(other), isNotNull);
  });

  test('refuses references that point outside photo storage', () async {
    await expectLater(
      photos.resolve('../../outside.jpg'),
      throwsA(isA<FileSystemException>()),
    );
  });
}
