/// Remembers whether the first-launch tour has been finished. Once it is,
/// the tour is never shown again.
abstract interface class OnboardingRepository {
  Future<bool> isCompleted();

  Future<void> complete();
}
