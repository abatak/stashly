import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../shell/tab_reselect.dart';
import '../../features/backup/presentation/screens/backup_screen.dart';
import '../../features/history/presentation/screens/history_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/items/data/models/item_status.dart';
import '../../features/items/presentation/screens/item_details_screen.dart';
import '../../features/items/presentation/screens/item_form_screen.dart';
import '../../features/items/presentation/screens/quick_add_screen.dart';
import '../../features/labels/presentation/screens/scan_screen.dart';
import '../../features/locations/presentation/screens/location_list_screen.dart';
import '../../features/moving/presentation/screens/move_screen.dart';
import '../../features/moving/presentation/screens/moves_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/onboarding/presentation/providers/onboarding_provider.dart';
import '../../features/search/presentation/screens/search_screen.dart';
import '../../features/settings/presentation/screens/language_settings_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/trash/presentation/screens/trash_screen.dart';
import '../shell/app_shell.dart';
import 'app_routes.dart';

/// All navigation for Stashly is declared here.
///
/// Home, Search, Places and History are tabs of [AppShell]; each keeps its
/// own navigation stack. Every other screen opens full screen above the
/// tabs.
GoRouter createAppRouter({required OnboardingProvider onboarding}) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: onboarding,
    redirect: (context, state) {
      if (!onboarding.isReady) return null;
      final onOnboarding = state.matchedLocation == AppRoutes.onboarding;
      if (!onboarding.isCompleted && !onOnboarding) {
        return AppRoutes.onboarding;
      }
      if (onboarding.isCompleted && onOnboarding) {
        return AppRoutes.home;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.stashLink,
        redirect: (context, state) => AppRoutes.homeWithStash,
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        navigatorContainerBuilder: (context, shell, children) =>
            AppTabStack(currentIndex: shell.currentIndex, children: children),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => ScrollToTopOnReselect(
                  tab: 0,
                  child: HomeScreen(
                    openStash:
                        state.uri.queryParameters[AppRoutes.stashQuery] == '1',
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.search,
                builder: (context, state) {
                  // Only lent/missing are filters; anything else opens
                  // plain search.
                  final parsed = ItemStatus.parse(
                    state.uri.queryParameters['status'],
                  );
                  final status = parsed == ItemStatus.inPlace ? null : parsed;
                  // Keyed by filter so a shortcut from home applies it even
                  // when the tab is already open.
                  final query = state.uri.queryParameters['q'];
                  return ScrollToTopOnReselect(
                    tab: 1,
                    child: SearchScreen(
                      key: ValueKey((status, query)),
                      initialStatus: status,
                      initialQuery: query,
                    ),
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.locations,
                builder: (context, state) => const ScrollToTopOnReselect(
                  tab: 2,
                  child: LocationListScreen(),
                ),
                routes: [
                  // Must stay before ':locationId' so "moving" is not read
                  // as a location id. Inside the Places tab, so opening a
                  // box from a move stays in the same tab.
                  GoRoute(
                    path: AppRoutes.movingSegment,
                    builder: (context, state) => const MovesScreen(),
                    routes: [
                      GoRoute(
                        path: ':moveId',
                        builder: (context, state) {
                          final id = state.pathParameters['moveId']!;
                          return MoveScreen(key: ValueKey(id), moveId: id);
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: ':locationId',
                    // Keyed by id so moving between two locations (for
                    // example from a scanned label) builds fresh state
                    // instead of reusing the old one.
                    builder: (context, state) {
                      final id = state.pathParameters['locationId']!;
                      return LocationListScreen(
                        key: ValueKey(id),
                        locationId: id,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.history,
                builder: (context, state) =>
                    const ScrollToTopOnReselect(tab: 3, child: HistoryScreen()),
              ),
            ],
          ),
        ],
      ),
      // Must stay before AppRoutes.item so "new" is not read as an item id.
      GoRoute(
        path: AppRoutes.newItem,
        pageBuilder: (context, state) => _sheetPage(
          state,
          ItemFormScreen(
            initialLocationId: state.uri.queryParameters['locationId'],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.quickAdd,
        pageBuilder: (context, state) => _sheetPage(
          state,
          QuickAddScreen(
            initialLocationId: state.uri.queryParameters['locationId'],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.editItem,
        pageBuilder: (context, state) {
          final id = state.pathParameters['itemId']!;
          return _sheetPage(
            state,
            ItemFormScreen(key: ValueKey('edit-$id'), itemId: id),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.item,
        builder: (context, state) {
          final id = state.pathParameters['itemId']!;
          return ItemDetailsScreen(key: ValueKey(id), itemId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.scan,
        pageBuilder: (context, state) => _sheetPage(state, const ScanScreen()),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.backup,
        builder: (context, state) => const BackupScreen(),
      ),
      GoRoute(
        path: AppRoutes.trash,
        builder: (context, state) => const TrashScreen(),
      ),
      GoRoute(
        path: AppRoutes.tour,
        builder: (context, state) => const OnboardingScreen(replay: true),
      ),
      GoRoute(
        path: AppRoutes.language,
        builder: (context, state) => const LanguageSettingsScreen(),
      ),
    ],
  );
}

/// A task that is finished or cancelled rather than navigated through
/// (adding, editing, scanning): it rises from the bottom on iOS and shows a
/// close button instead of back.
Page<void> _sheetPage(GoRouterState state, Widget child) {
  return MaterialPage<void>(
    key: state.pageKey,
    fullscreenDialog: true,
    child: child,
  );
}
