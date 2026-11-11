import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/accessibility/app_accessibility.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../onboarding_slides.dart';
import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_navigation.dart';
import '../widgets/onboarding_page_content.dart';
import '../widgets/onboarding_progress.dart';

/// First-launch tour: three swipeable pages, a progress bar with Skip on
/// top and one primary action at the bottom. Finishing or skipping it is
/// saved, so the tour is shown only on the very first launch.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  late final PageController _controller = PageController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _page {
    if (!_controller.hasClients) return 0;
    return _controller.page ?? _controller.initialPage.toDouble();
  }

  int get _roundedPage => _page.round().clamp(0, 2);

  Future<void> _goTo(int page) async {
    final duration = motionAware(context, AppSpacing.theme);
    if (duration == Duration.zero) {
      _controller.jumpToPage(page);
      return;
    }
    await _controller.animateToPage(
      page,
      duration: duration,
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _complete() async {
    await context.read<OnboardingProvider>().complete();
  }

  Future<void> _onPop(bool didPop, Object? result) async {
    if (didPop) return;
    if (_roundedPage > 0) {
      await _goTo(_roundedPage - 1);
      return;
    }
    await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final slides = OnboardingSlides.all(context.l10n);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: _onPop,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, pageView) {
                final isLastPage = _roundedPage == slides.length - 1;
                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: OnboardingProgress(
                            controller: _controller,
                            pageCount: slides.length,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        // Skip never takes more than a third of the row, so
                        // long translations cannot squeeze the progress bar.
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width / 3,
                          ),
                          child: OnboardingSkipButton(
                            visible: !isLastPage,
                            onSkip: _complete,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Expanded(child: pageView!),
                    OnboardingNavigation(
                      isLastPage: isLastPage,
                      onNext: () => _goTo(_roundedPage + 1),
                      onGetStarted: _complete,
                    ),
                  ],
                );
              },
              child: PageView.builder(
                controller: _controller,
                // Keeps the next page built, so its picture is decoded
                // before the swipe rather than during it.
                allowImplicitScrolling: true,
                itemCount: slides.length,
                itemBuilder: (context, index) {
                  return OnboardingPageContent(
                    slide: slides[index],
                    index: index,
                    controller: _controller,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
