import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:stashly/features/search/data/repositories/recent_search_repository_impl.dart';
import 'package:stashly/features/search/data/repositories/recent_search_repository.dart';

void main() {
  group('RecentSearches.add', () {
    test('puts the newest first and moves a repeat to the front', () {
      var searches = <String>[];
      for (final query in ['keys', 'hdmi', 'Keys']) {
        searches = RecentSearches.add(searches, query);
      }
      expect(searches, ['Keys', 'hdmi']);
    });

    test('ignores blank and very long queries', () {
      expect(RecentSearches.add(['keys'], '   '), ['keys']);
      expect(RecentSearches.add(['keys'], 'x' * 81), ['keys']);
      expect(RecentSearches.add([], '  passport '), ['passport']);
    });

    test('keeps at most eight', () {
      var searches = <String>[];
      for (var i = 0; i < 12; i++) {
        searches = RecentSearches.add(searches, 'query $i');
      }
      expect(searches, hasLength(RecentSearches.maxCount));
      expect(searches.first, 'query 11');
    });

    test('sanitize drops anything that is not a usable query', () {
      expect(RecentSearches.sanitize(['keys', 42, null, '', 'KEYS', 'hdmi']), [
        'keys',
        'hdmi',
      ]);
    });
  });

  group('RecentSearchRepositoryImpl', () {
    late Directory documents;
    late RecentSearchRepositoryImpl repository;

    setUp(() async {
      documents = await Directory.systemTemp.createTemp('stashly_recent_');
      repository = RecentSearchRepositoryImpl(
        documentsDirectory: () async => documents,
      );
    });

    tearDown(() => documents.delete(recursive: true));

    File file() =>
        File(p.join(documents.path, 'stashly', 'recent_searches.json'));

    test('reads back what it saved', () async {
      expect(await repository.load(), isEmpty);
      await repository.save(['hdmi', 'keys']);
      expect(await repository.load(), ['hdmi', 'keys']);
    });

    test('treats a damaged or unexpected file as empty', () async {
      await file().create(recursive: true);
      await file().writeAsString('{not json');
      expect(await repository.load(), isEmpty);

      await file().writeAsString('{"searches": ["keys"]}');
      expect(await repository.load(), isEmpty);

      await file().writeAsString('["keys", 3, "keys"]');
      expect(await repository.load(), ['keys']);
    });

    test('ignores a file far too large to be a search list', () async {
      await file().create(recursive: true);
      await file().writeAsString('["${'x' * 20000}"]');
      expect(await repository.load(), isEmpty);
    });
  });
}
