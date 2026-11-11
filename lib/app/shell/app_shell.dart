import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/state/data_changes.dart';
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
