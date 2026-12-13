/// Facts about the app shown in the About dialog. These never change from
/// one release to the next; the version comes from pubspec.yaml instead.
abstract final class AppInfo {
  static const String developer = 'Antonio Batak';
  static const int releaseYear = 2026;

  /// "1.0.0" is shown as "1.0" and "1.1.0" as "1.1"; a real patch number
  /// ("1.1.2") is kept.
  static String displayVersion(String version) =>
      version.endsWith('.0') && '.'.allMatches(version).length == 2
      ? version.substring(0, version.length - 2)
      : version;
}
