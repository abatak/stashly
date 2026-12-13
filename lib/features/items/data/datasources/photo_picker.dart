enum PhotoSource { camera, gallery }

/// Lets the user take a photo or choose one from the device's gallery.
abstract interface class PhotoPicker {
  /// Returns the path of a temporary image file, or null when the user
  /// cancels. Throws a failure when the photo cannot be obtained, for
  /// example because camera access was denied.
  Future<String?> pickPhoto(PhotoSource source);
}
