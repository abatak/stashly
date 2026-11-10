/// Base type for expected failures.
///
/// [message] is safe to show to users; technical details stay in the data layer.
sealed class Failure implements Exception {
  const Failure(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

class DatabaseFailure extends Failure {
  const DatabaseFailure([
    super.message = 'Stashly could not open its local storage.',
  ]);
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}

/// Files such as item photos could not be read or written.
class StorageFailure extends Failure {
  const StorageFailure(super.message);
}

/// The user has not allowed access to a device feature, such as the camera.
class PermissionFailure extends Failure {
  const PermissionFailure(super.message);
}

/// Speech recognition could not be used.
class SpeechFailure extends Failure {
  const SpeechFailure(super.message);
}

/// The device's notification system could not be used.
class NotificationFailure extends Failure {
  const NotificationFailure(super.message);
}

class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Something went wrong.']);
}
