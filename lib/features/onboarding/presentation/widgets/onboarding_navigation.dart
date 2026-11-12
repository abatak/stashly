import 'package:flutter/material.dart';

import '../../../../core/accessibility/app_accessibility.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_button.dart';

/// The bottom actions: "Back" from the second page on, and the primary
/// "Next", which becomes "Get Started" on the last page.
class OnboardingNavigation extends StatelessWidget {
  const OnboardingNavigation({
    required this.isFirstPage,
    required this.isLastPage,
    required this.onBack,
    required this.onNext,
    required this.onGetStarted,
    super.key,
  });

  final bool isFirstPage;
  final bool isLastPage;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onGetStarted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Center(
        child: ConstrainedBox(
          // Phone-width button even on tablets and in landscape.
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxButtonWidth,
          ),
          child: Row(
            children: [
              // Slides in from the side rather than popping in.
              AnimatedSize(
                duration: motionAware(context, AppSpacing.fade),
                curve: Curves.easeOutCubic,
                child: isFirstPage
                    ? const SizedBox(height: AppSpacing.buttonHeight)
                    : Padding(
                        padding: const EdgeInsetsDirectional.only(
                          end: AppSpacing.sm,
                        ),
                        child: _BackButton(onPressed: onBack),
                      ),
              ),
              Expanded(child: _primary(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _primary(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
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
                isLastPage ? Icons.check_rounded : Icons.arrow_forward_rounded,
                size: AppSpacing.iconSm,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.outlined(
      onPressed: onPressed,
      tooltip: context.l10n.previousPage,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(AppSpacing.buttonHeight),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusTile),
        ),
      ),
      icon: const Icon(Icons.arrow_back_rounded),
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
