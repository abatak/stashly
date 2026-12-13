/// Suggests what is in a photo, on the device, so a new item can be named
/// with one tap.
abstract interface class PhotoLabeler {
  /// Up to [PhotoLabeler.maxSuggestions] short names for what the photo
  /// shows, most likely first. Empty when nothing is recognised or the
  /// device cannot tell; never throws.
  Future<List<String>> suggestNames(String imagePath);

  static const int maxSuggestions = 3;
}
