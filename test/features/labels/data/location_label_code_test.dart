import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/features/labels/data/models/location_label_code.dart';

void main() {
  const id = '3f2b8c1e-4d5a-4b6c-8d7e-9f0a1b2c3d4e';

  test('encodes a location id as a Stashly link', () {
    expect(LocationLabelCode.encode(id), 'stashly://open/locations/$id');
  });

  test('round-trips through parse', () {
    expect(LocationLabelCode.parse(LocationLabelCode.encode(id)), id);
  });

  test('accepts surrounding whitespace and upper-case ids', () {
    expect(
      LocationLabelCode.parse(
        '  stashly://open/locations/${id.toUpperCase()} ',
      ),
      id,
    );
  });

  test('refuses to encode something that is not a UUID', () {
    expect(() => LocationLabelCode.encode('garage'), throwsArgumentError);
  });

  group('rejects', () {
    final rejected = <String, String?>{
      'null': null,
      'empty': '',
      'plain text': 'Garage shelf',
      'web link': 'https://example.com/locations/$id',
      'other scheme': 'other://open/locations/$id',
      'other host': 'stashly://evil/locations/$id',
      'item path': 'stashly://open/items/$id',
      'extra segment': 'stashly://open/locations/$id/edit',
      'not a uuid': 'stashly://open/locations/garage',
      'query': 'stashly://open/locations/$id?x=1',
      'fragment': 'stashly://open/locations/$id#top',
      'user info': 'stashly://me@open/locations/$id',
      'path traversal': 'stashly://open/locations/../items/$id',
    };
    for (final entry in rejected.entries) {
      test(entry.key, () {
        expect(LocationLabelCode.parse(entry.value), isNull);
      });
    }
  });
}
