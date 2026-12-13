import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/utils/app_accessibility.dart';
import '../../core/extensions/app_l10n.dart';
import 'tab_reselect.dart';
import '../../core/services/data_changes.dart';
import '../../core/theme/app_spacing.dart';
import '../../features/startup/presentation/widgets/startup_gate.dart';
import '../router/app_routes.dart';
import 'app_navigation_bar.dart';

/// Home, Search, Places and History tabs under the floating navigation bar,
/// whose central button stashes a new item.
class AppShell extends StatefulWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _reselect = TabReselect();

  /// When Back was last pressed on Home, for "press back again to exit".
  DateTime? _homeBackAt;

  @override
  void dispose() {
    _reselect.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.navigationShell.currentIndex ==
        widget.navigationShell.currentIndex) {
      return;
    }
    // The tab being left keeps its state offstage: close its keyboard, and
    // let the tab being shown pick up changes made on the other tabs.
    FocusManager.instance.primaryFocus?.unfocus();
    final changes = context.read<DataChanges>();
    WidgetsBinding.instance.addPostFrameCallback((_) => changes.changed());
  }

  /// Quick add from the central button; every tab may show the new item.
  Future<void> _stash(BuildContext context) async {
    final changes = context.read<DataChanges>();
    await context.push(AppRoutes.quickAdd);
    changes.changed();
  }

  void _select(int index) {
    final shell = widget.navigationShell;
    final reselected = index == shell.currentIndex;
    // Tapping the open tab again goes back to its first screen, or to the
    // top of it when already there.
    if (reselected) _reselect.reselect(index);
    shell.goBranch(index, initialLocation: reselected);
  }

  /// Back with nothing left to close: another tab returns to Home; on
  /// Android, Home asks for a second Back before closing the app, so one
  /// accidental press doesn't throw the user out.
  void _onBack() {
    if (widget.navigationShell.currentIndex != 0) {
      _select(0);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final now = DateTime.now();
    final last = _homeBackAt;
    if (last != null && now.difference(last) < AppSpacing.exitConfirm) {
      _homeBackAt = null;
      messenger.hideCurrentSnackBar();
      SystemNavigator.pop();
      return;
    }
    _homeBackAt = now;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.pressBackAgainToExit),
          duration: AppSpacing.exitConfirm,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    // Read, not watched: tabs listen for taps themselves.
    return ChangeNotifierProvider<TabReselect>.value(
      value: _reselect,
      child: _buildShell(context),
    );
  }

  Widget _buildShell(BuildContext context) {
    final shell = widget.navigationShell;
    // iOS has no system Back on Home, so only Android confirms leaving.
    final confirmExit = Theme.of(context).platform == TargetPlatform.android;
    return StartupGate(
      child: PopScope(
        canPop: shell.currentIndex == 0 && !confirmExit,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _onBack();
        },
        child: Scaffold(
          // The bar floats over the pages; their scroll padding includes it.
          extendBody: true,
          body: shell,
          bottomNavigationBar: AppNavigationBar(
            selectedIndex: shell.currentIndex,
            onSelected: _select,
            onStash: () => _stash(context),
          ),
        ),
      ),
    );
  }
}

/// Keeps every visited tab alive, but only the shown one animating and in
/// Hero flights: the same item can have a thumbnail on two tabs, and
/// duplicate hero tags in one route break the photo transition. The tab
/// being shown fades in with a slight zoom (Material fade-through).
class AppTabStack extends StatefulWidget {
  const AppTabStack({
    required this.currentIndex,
    required this.children,
    super.key,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  State<AppTabStack> createState() => _AppTabStackState();
}

class _AppTabStackState extends State<AppTabStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    value: 1,
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );
  late final Animation<double> _scale = Tween<double>(
    begin: AppSpacing.tabSwitchScale,
    end: 1,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  @override
  void didUpdateWidget(AppTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex == widget.currentIndex) return;
    final duration = motionAware(context, AppSpacing.tabSwitch);
    if (duration == Duration.zero) {
      _controller.value = 1;
      return;
    }
    _controller
      ..duration = duration
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: widget.currentIndex,
      children: [
        for (final (index, child) in widget.children.indexed)
          _tab(child, shown: index == widget.currentIndex),
      ],
    );
  }

  // The same widgets for every tab, shown or not, so switching never
  // rebuilds a tab's state; only the animations change.
  Widget _tab(Widget child, {required bool shown}) {
    return TickerMode(
      enabled: shown,
      child: HeroMode(
        enabled: shown,
        child: FadeTransition(
          opacity: shown ? _fade : kAlwaysCompleteAnimation,
          child: ScaleTransition(
            scale: shown ? _scale : kAlwaysCompleteAnimation,
            child: child,
          ),
        ),
      ),
    );
  }
}
