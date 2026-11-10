/// Remembers whether the first-launch tour has been finished.
abstract interface class OnboardingRepository {
  Future<bool> isCompleted();

  Future<void> complete();

  /// Clears the flag so the tour can be shown again during development.
  Future<void> resetOnboarding();
}
