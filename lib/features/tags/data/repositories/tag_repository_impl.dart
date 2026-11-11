import 'package:sqflite/sqflite.dart';

import '../../../../core/database/database_errors.dart';
import '../../../../core/database/record_metadata.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/tag.dart';
import '../../domain/repositories/tag_repository.dart';
import '../../domain/entities/tag_usage.dart';
import '../datasources/tag_local_data_source.dart';

class TagRepositoryImpl implements TagRepository {
  TagRepositoryImpl(
    this._dataSource, {
    this._clock = systemClock,
    this._generateId = generateRecordId,
  });

  final TagLocalDataSource _dataSource;
  final Clock _clock;
  final IdGenerator _generateId;

  static const String _logName = 'TagRepository';
  static const int _maxNameLength = 32;
  static const _itemGone = NotFoundFailure('This item no longer exists.');

  @override
  Future<Tag> getOrCreateTag(String name) async {
    final validName = _validatedName(name);
    return guardDatabaseCall(
      () => _getOrCreate(validName),
      logName: _logName,
      failureMessage: 'Stashly could not save the tag.',
      mapError: _mapWriteError,
    );
  }

  @override
  Future<List<Tag>> getAllTags() => guardDatabaseCall(
    _dataSource.findAll,
    logName: _logName,
    failureMessage: 'Stashly could not load your tags.',
  );

  @override
  Future<List<TagUsage>> getTagUsage({int limit = 12}) => guardDatabaseCall(
    () => _dataSource.findUsage(limit: limit),
    logName: _logName,
    failureMessage: 'Stashly could not load your tags.',
  );

  @override
  Future<List<Tag>> getTagsForItem(String itemId) => guardDatabaseCall(
    () => _dataSource.findForItem(itemId),
    logName: _logName,
    failureMessage: 'Stashly could not load the tags.',
  );

  @override
  Future<Map<String, List<Tag>>> getTagsForItems(Set<String> itemIds) =>
      guardDatabaseCall(
        () => _dataSource.findForItems(itemIds),
        logName: _logName,
        failureMessage: 'Stashly could not load the tags.',
      );

  @override
  Future<List<Tag>> setItemTags(String itemId, Iterable<String> names) async {
    final uniqueNames = <String>[];
    final seen = <String>{};
    for (final name in names) {
      if (name.trim().isEmpty) continue;
      final validName = _validatedName(name);
      if (!seen.add(validName.toLowerCase())) continue;
      uniqueNames.add(validName);
    }
    return guardDatabaseCall(
      () async {
        final tags = <Tag>[
          for (final name in uniqueNames) await _getOrCreate(name),
        ];
        await _dataSource.replaceItemTags(
          itemId,
          tags.map((tag) => tag.id).toList(),
        );
        tags.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
        return tags;
      },
      logName: _logName,
      failureMessage: 'Stashly could not save the tags.',
      mapError: _mapWriteError,
    );
  }

  @override
  Future<Tag> addTagToItem(String itemId, String name) async {
    final validName = _validatedName(name);
    return guardDatabaseCall(
      () async {
        final tag = await _getOrCreate(validName);
        await _dataSource.addItemTag(itemId, tag.id);
        return tag;
      },
      logName: _logName,
      failureMessage: 'Stashly could not save the tag.',
      mapError: _mapWriteError,
    );
  }

  @override
  Future<void> removeTagFromItem(String itemId, String tagId) =>
      guardDatabaseCall(
        () => _dataSource.removeItemTag(itemId, tagId),
        logName: _logName,
        failureMessage: 'Stashly could not remove the tag.',
      );

  Future<Tag> _getOrCreate(String name) async {
    final existing = await _dataSource.findByName(name);
    if (existing != null) return existing;

    final tag = Tag(id: _generateId(), name: name, createdAt: _clock());
    try {
      await _dataSource.insertTag(tag);
      return tag;
    } on DatabaseException catch (error) {
      if (!error.isUniqueConstraintError()) rethrow;
      final raced = await _dataSource.findByName(name);
      if (raced != null) return raced;
      rethrow;
    }
  }

  String _validatedName(String name) {
    var trimmed = name.trim();
    if (trimmed.startsWith('#')) trimmed = trimmed.substring(1).trim();
    if (trimmed.isEmpty) {
      throw const ValidationFailure('Enter a tag name.');
    }
    if (trimmed.length > _maxNameLength) {
      throw const ValidationFailure('Tag names can be at most 32 characters.');
    }
    return trimmed;
  }

  Failure? _mapWriteError(DatabaseException error) {
    if (error.isForeignKeyViolation) return _itemGone;
    if (error.isUniqueConstraintError()) {
      return const ValidationFailure('A tag with this name already exists.');
    }
    return null;
  }
}
