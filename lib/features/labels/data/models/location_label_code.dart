/// The text stored in a Stashly QR label.
///
/// A label holds `stashly://open/locations/<uuid>`. The path matches the
/// app's location route, so the same link also works as a deep link when
/// the label is scanned with the phone's own camera app.
abstract final class LocationLabelCode {
  static const String scheme = 'stashly';
  static const String host = 'open';
  static const String _segment = 'locations';

  static final RegExp _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  static String encode(String locationId) {
    if (!_uuid.hasMatch(locationId)) {
      throw ArgumentError.value(locationId, 'locationId', 'Not a UUID');
    }
    return Uri(
      scheme: scheme,
      host: host,
      pathSegments: [_segment, locationId],
    ).toString();
  }

  /// The location id in [raw], or null when [raw] is not a Stashly label.
  ///
  /// Scanned text is untrusted: anything other than the exact Stashly
  /// format (including web links) is rejected and never opened.
  static String? parse(String? raw) {
    final text = raw?.trim();
    if (text == null || text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    if (uri == null) return null;
    if (uri.scheme != scheme || uri.host != host) return null;
    if (uri.hasQuery || uri.hasFragment || uri.userInfo.isNotEmpty) {
      return null;
    }
    final segments = uri.pathSegments;
    if (segments.length != 2 || segments.first != _segment) return null;
    final id = segments.last;
    return _uuid.hasMatch(id) ? id.toLowerCase() : null;
  }
}
