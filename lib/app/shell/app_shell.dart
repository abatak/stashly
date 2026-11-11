import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/state/data_changes.dart';
import '../../features/startup/presentation/widgets/startup_gate.dart';
import 'app_drawer.dart';
import 'app_navigation_bar.dart';

/// Home, Search and Locations tabs with the bottom navigation bar, and the
/// side menu opened from [AppDrawerButton].
class AppShell extends StatefulWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  /// Opens the side menu of the enclosing shell.
  static void openDrawer(BuildContext context) {
    context.findAncestorStateOfType<_AppShellState>()?._openDrawer();
  }

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey();

  void _openDrawer() => _scaffoldKey.currentState?.openDrawer();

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

  void _select(int index) {
    final shell = widget.navigationShell;
    // Tapping the open tab again goes back to its first screen.
    shell.goBranch(index, initialLocation: index == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.navigationShell;
    return StartupGate(
      // Back on another tab returns to Home before leaving the app.
      child: PopScope(
        canPop: shell.currentIndex == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _select(0);
        },
        child: Scaffold(
          key: _scaffoldKey,
          drawer: const AppDrawer(),
          // Edge swipes stay with the iOS back gesture of the tab stacks.
          drawerEnableOpenDragGesture: false,
          body: shell,
          bottomNavigationBar: AppNavigationBar(
            selectedIndex: shell.currentIndex,
            onSelected: _select,
          ),
        ),
      ),
    );
  }
}

/// The hamburger button that opens the side menu, for the tab screens.
class AppDrawerButton extends StatelessWidget {
  const AppDrawerButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: context.l10n.openMenu,
      icon: const Icon(Icons.menu_rounded),
      onPressed: () => AppShell.openDrawer(context),
    );
  }
}

/// Keeps every visited tab alive but only the shown one in Hero flights:
/// the same item can have a thumbnail on two tabs, and duplicate hero tags
/// in one route break the photo transition.
class AppTabStack extends StatelessWidget {
  const AppTabStack({
    required this.currentIndex,
    required this.children,
    super.key,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: currentIndex,
      children: [
        for (final (index, child) in children.indexed)
          HeroMode(enabled: index == currentIndex, child: child),
      ],
    );
  }
}
