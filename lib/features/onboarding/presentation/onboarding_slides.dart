import '../../../core/l10n/app_l10n.dart';
import 'widgets/onboarding_scenes.dart';

/// Copy and artwork for one page of the first-launch tour.
class OnboardingSlide {
  const OnboardingSlide({
    required this.scene,
    required this.title,
    required this.description,
    required this.imageLabel,
  });

  final OnboardingScene scene;
  final String title;
  final String description;
  final String imageLabel;
}

abstract final class OnboardingSlides {
  static List<OnboardingSlide> all(AppLocalizations l10n) => [
    OnboardingSlide(
      scene: OnboardingScene.remember,
      title: l10n.onboardingRememberTitle,
      description: l10n.onboardingRememberDescription,
      imageLabel: l10n.onboardingRememberImageLabel,
    ),
    OnboardingSlide(
      scene: OnboardingScene.find,
      title: l10n.onboardingFindTitle,
      description: l10n.onboardingFindDescription,
      imageLabel: l10n.onboardingFindImageLabel,
    ),
    OnboardingSlide(
      scene: OnboardingScene.space,
      title: l10n.onboardingSpaceTitle,
      description: l10n.onboardingSpaceDescription,
      imageLabel: l10n.onboardingSpaceImageLabel,
    ),
  ];
}
