import 'dart:developer' as developer;

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/error/failures.dart';
import '../../domain/services/photo_picker.dart';

/// [PhotoPicker] backed by the system camera and photo picker.
///
/// Photos are scaled down and compressed while picking, which keeps stored
/// files small without a separate image-processing step.
class DevicePhotoPicker implements PhotoPicker {
  DevicePhotoPicker([ImagePicker? imagePicker])
    : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  /// Longest side in pixels; plenty to recognise an item on any phone.
  static const double maxDimension = 1600;
  static const int jpegQuality = 80;

  @override
  Future<String?> pickPhoto(PhotoSource source) async {
    try {
      final photo = await _imagePicker.pickImage(
        source: switch (source) {
          PhotoSource.camera => ImageSource.camera,
          PhotoSource.gallery => ImageSource.gallery,
        },
        maxWidth: maxDimension,
        maxHeight: maxDimension,
        imageQuality: jpegQuality,
        // Avoids asking for full photo library access on iOS.
        requestFullMetadata: false,
      );
      return photo?.path;
    } on PlatformException catch (error) {
      developer.log('Photo picker failed (${error.code})', name: 'PhotoPicker');
      throw switch (error.code) {
        'camera_access_denied' => const PermissionFailure(
          'Camera access is required to take a photo. You can allow access '
          'in Settings or choose a photo from your gallery.',
        ),
        'photo_access_denied' => const PermissionFailure(
          'Photo access is required to choose a photo. You can allow access '
          'in Settings or take a photo instead.',
        ),
        'no_available_camera' => const UnknownFailure(
          'No camera is available. Choose a photo from your gallery instead.',
        ),
        'invalid_image' => const ValidationFailure(
          'This image can’t be used. Choose a different photo.',
        ),
        _ => const UnknownFailure('Stashly could not get the photo.'),
      };
    }
  }
}
