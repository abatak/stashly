/// What a backup file says about itself.
class BackupManifest {
  const BackupManifest({
    required this.schemaVersion,
    required this.createdAt,
    required this.itemCount,
    required this.photoCount,
  });

  /// Only backups made by Stashly in this format can be restored.
  static const String app = 'stashly';
  static const int format = 1;

  final int schemaVersion;
  final DateTime createdAt;
  final int itemCount;
  final int photoCount;

  Map<String, Object> toJson() => {
    'app': app,
    'format': format,
    'schemaVersion': schemaVersion,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'items': itemCount,
    'photos': photoCount,
  };

  /// Null when [json] is not a manifest this version understands.
  static BackupManifest? tryParse(Object? json) {
    if (json is! Map<String, Object?>) return null;
    if (json['app'] != app || json['format'] != format) return null;
    final schema = json['schemaVersion'];
    final created = DateTime.tryParse('${json['createdAt']}');
    final items = json['items'];
    final photos = json['photos'];
    if (schema is! int || schema < 1 || created == null) return null;
    if (items is! int || items < 0 || photos is! int || photos < 0) {
      return null;
    }
    return BackupManifest(
      schemaVersion: schema,
      createdAt: created.toUtc(),
      itemCount: items,
      photoCount: photos,
    );
  }
}
