import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/recent_searches.dart';

/// Keeps recent searches as a small JSON list in the app documents folder.
class RecentSearchRepositoryImpl implements RecentSearchRepository {
  RecentSearchRepositoryImpl({
    this.documentsDirectory = getApplicationDocumentsDirectory,
  });

  final Future<Directory> Function() documentsDirectory;

  static const String _logName = 'RecentSearches';
  static const String _fileName = 'recent_searches.json';

  /// Far more than [RecentSearches.maxCount] entries ever need.
  static const int _maxFileBytes = 16 * 1024;

  @override
  Future<List<String>> load() async {
    try {
      final file = await _file();
      if (!await file.exists() || await file.length() > _maxFileBytes) {
        return const [];
      }
      final decoded = jsonDecode(await file.readAsString());
      return decoded is List ? RecentSearches.sanitize(decoded) : const [];
    } on Object catch (error) {
      developer.log(
        'Could not load recent searches (${error.runtimeType})',
        name: _logName,
      );
      return const [];
    }
  }

  @override
  Future<void> save(List<String> searches) async {
    try {
      final file = await _file();
      await file.parent.create(recursive: true);
      await file.writeAsString(jsonEncode(searches));
    } on Object catch (error) {
      developer.log(
        'Could not save recent searches (${error.runtimeType})',
        name: _logName,
      );
    }
  }

  Future<File> _file() async {
    final documents = await documentsDirectory();
    return File(p.join(documents.path, 'stashly', _fileName));
  }
}
