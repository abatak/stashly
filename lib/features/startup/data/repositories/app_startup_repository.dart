/// Prepares everything the app needs before it can be used offline.
///
/// The contract stays free of sqflite so a different or additional data source
/// can be added later without touching the presentation layer.
abstract interface class AppStartupRepository {
  /// Completes when local storage is ready, throws a failure otherwise.
  Future<void> initializeLocalStorage();
}
