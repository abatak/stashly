import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/utils/app_accessibility.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../widgets/onboarding_slides.dart';
import '../providers/onboarding_provider.dart';
import '../widgets/onboarding_illustration.dart';
import '../widgets/onboarding_motion.dart';
import '../widgets/onboarding_navigation.dart';
import '../widgets/onboarding_page_content.dart';
import '../widgets/onboarding_progress.dart';

/// First-launch tour: three swipeable pages, tappable progress with Skip on
/// top, and Back and Next at the bottom. Finishing or skipping it is saved,
/// so the tour is shown only on the very first launch. Settings can open it
/// again as a [replay], which just closes when finished or skipped.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({this.replay = false, super.key});

  /// Opened from Settings rather than on first launch.
  final bool replay;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final PageController _controller = PageController()
    ..addListener(_onScroll);

  /// The page nearest the centre. Only the buttons listen to it, so they
  /// rebuild when the page changes rather than on every frame of a swipe.
  final ValueNotifier<int> _current = ValueNotifier(0);

  static const int _pageCount = 3;

  /// Around the top bar and buttons. The pager itself runs edge to edge,
  /// so the cards' glow is not cut off at its sides while swiping.
  static const EdgeInsets _sidePadding = EdgeInsets.symmetric(
    horizontal: AppSpacing.md,
  );

  @override
  void dispose() {
    _controller.dispose();
    _current.dispose();
    super.dispose();
  }

  void _onScroll() {
    final page = onboardingPage(_controller).round().clamp(0, _pageCount - 1);
    if (page == _current.value) return;
    _current.value = page;
    // A light tick as each page snaps into place.
    HapticFeedback.selectionClick();
  }

  Future<void> _goTo(int page) async {
    final target = page.clamp(0, _pageCount - 1);
    if (!_controller.hasClients) return;
    final duration = motionAware(context, AppSpacing.pageSlide);
    if (duration == Duration.zero) {
      _controller.jumpToPage(target);
      return;
    }
    await _controller.animateToPage(
      target,
      duration: duration,
      curve: Curves.easeInOutCubic,
    );
  }

  Future<void> _complete() async {
    if (widget.replay) {
      context.pop();
      return;
    }
    await context.read<OnboardingProvider>().complete();
  }

  Future<void> _onPop(bool didPop, Object? result) async {
    if (didPop) return;
    if (_current.value > 0) {
      await _goTo(_current.value - 1);
      return;
    }
    if (widget.replay) {
      if (mounted) context.pop();
      return;
    }
    await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final slides = OnboardingSlides.all(context.l10n);
    assert(slides.length == _pageCount, 'Update _pageCount');
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: _onPop,
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: OnboardingBackdrop(
                controller: _controller,
                tones: [for (final slide in slides) slide.tone],
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: _sidePadding,
                    child: _TopBar(
                      controller: _controller,
                      current: _current,
                      pageCount: _pageCount,
                      onSelect: _goTo,
                      onSkip: _complete,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      // Keeps the next page built, so it is laid out
                      // before the swipe rather than during it.
                      allowImplicitScrolling: true,
                      itemCount: slides.length,
                      itemBuilder: (context, index) => OnboardingPageContent(
                        slide: slides[index],
                        index: index,
                        controller: _controller,
                      ),
                    ),
                  ),
                  Padding(
                    padding: _sidePadding,
                    child: ValueListenableBuilder<int>(
                      valueListenable: _current,
                      builder: (context, page, _) => OnboardingNavigation(
                        isFirstPage: page == 0,
                        isLastPage: page == _pageCount - 1,
                        onBack: () => _goTo(page - 1),
                        onNext: () => _goTo(page + 1),
                        onGetStarted: _complete,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Progress segments, and Skip at the end until the last page.
class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.controller,
    required this.current,
    required this.pageCount,
    required this.onSelect,
    required this.onSkip,
  });

  final PageController controller;
  final ValueNotifier<int> current;
  final int pageCount;
  final ValueChanged<int> onSelect;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OnboardingProgress(
            controller: controller,
            pageCount: pageCount,
            onSelect: onSelect,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        // Skip never takes more than a third of the row, so long
        // translations cannot squeeze the progress.
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width / 3,
          ),
          child: ValueListenableBuilder<int>(
            valueListenable: current,
            builder: (context, page, _) => OnboardingSkipButton(
              visible: page != pageCount - 1,
              onSkip: onSkip,
            ),
          ),
        ),
      ],
    );
  }
}
