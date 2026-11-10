import 'package:flutter/material.dart';

import '../../../../core/accessibility/app_accessibility.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_button.dart';

/// Full-width primary action: "Next", and "Get Started" on the last page.
class OnboardingNavigation extends StatelessWidget {
  const OnboardingNavigation({
    required this.isLastPage,
    required this.onNext,
    required this.onGetStarted,
    super.key,
  });

  final bool isLastPage;
  final VoidCallback onNext;
  final VoidCallback onGetStarted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Center(
        child: ConstrainedBox(
          // Phone-width button even on tablets and in landscape.
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxButtonWidth,
          ),
          child: Semantics(
            button: true,
            label: isLastPage ? l10n.getStartedLabel : l10n.nextPage,
            excludeSemantics: true,
            child: GlassButton(
              onPressed: isLastPage ? onGetStarted : onNext,
              child: AnimatedSwitcher(
                duration: motionAware(context, AppSpacing.fade),
                child: Row(
                  key: ValueKey(isLastPage),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        isLastPage ? l10n.getStarted : l10n.next,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Icon(
                      isLastPage
                          ? Icons.check_rounded
                          : Icons.arrow_forward_rounded,
                      size: AppSpacing.iconSm,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Skip" in the top bar. Hidden on the last page, where "Get Started"
/// already finishes the tour.
class OnboardingSkipButton extends StatelessWidget {
  const OnboardingSkipButton({
    required this.visible,
    required this.onSkip,
    super.key,
  });

  final bool visible;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AnimatedSwitcher(
      duration: motionAware(context, AppSpacing.fade),
      child: !visible
          ? const SizedBox(key: ValueKey('no-skip'), height: 48)
          : Semantics(
              key: const ValueKey('skip'),
              button: true,
              label: l10n.skipOnboarding,
              excludeSemantics: true,
              child: TextButton(
                onPressed: onSkip,
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                child: Text(
                  l10n.skip,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
    );
  }
}
