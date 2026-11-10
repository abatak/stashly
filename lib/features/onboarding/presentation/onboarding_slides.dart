import '../../../core/l10n/app_l10n.dart';

/// Copy and artwork for one page of the first-launch tour.
class OnboardingSlide {
  const OnboardingSlide({
    required this.assetPath,
    required this.title,
    required this.description,
    required this.imageLabel,
  });

  final String assetPath;
  final String title;
  final String description;
  final String imageLabel;
}

abstract final class OnboardingSlides {
  static List<OnboardingSlide> all(AppLocalizations l10n) => [
    OnboardingSlide(
      assetPath: 'assets/onboarding/onboarding_remember.png',
      title: l10n.onboardingRememberTitle,
      description: l10n.onboardingRememberDescription,
      imageLabel: l10n.onboardingRememberImageLabel,
    ),
    OnboardingSlide(
      assetPath: 'assets/onboarding/onboarding_find.png',
      title: l10n.onboardingFindTitle,
      description: l10n.onboardingFindDescription,
      imageLabel: l10n.onboardingFindImageLabel,
    ),
    OnboardingSlide(
      assetPath: 'assets/onboarding/onboarding_space.png',
      title: l10n.onboardingSpaceTitle,
      description: l10n.onboardingSpaceDescription,
      imageLabel: l10n.onboardingSpaceImageLabel,
    ),
  ];
}
