import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation/tab_reselect.dart';
import '../../features/backup/presentation/pages/backup_page.dart';
import '../../features/history/presentation/pages/history_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/items/domain/entities/item_status.dart';
import '../../features/items/presentation/pages/item_details_page.dart';
import '../../features/items/presentation/pages/item_form_page.dart';
import '../../features/items/presentation/pages/quick_add_page.dart';
import '../../features/labels/presentation/pages/scan_page.dart';
import '../../features/locations/presentation/pages/location_list_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/onboarding/presentation/providers/onboarding_provider.dart';
import '../../features/search/presentation/pages/search_page.dart';
import '../../features/settings/presentation/pages/language_settings_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/trash/presentation/pages/trash_page.dart';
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
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingPage(),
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
                builder: (context, state) =>
                    const ScrollToTopOnReselect(tab: 0, child: HomePage()),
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
                  return ScrollToTopOnReselect(
                    tab: 1,
                    child: SearchPage(
                      key: ValueKey(status),
                      initialStatus: status,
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
                  child: LocationListPage(),
                ),
                routes: [
                  GoRoute(
                    path: ':locationId',
                    // Keyed by id so moving between two locations (for
                    // example from a scanned label) builds fresh state
                    // instead of reusing the old one.
                    builder: (context, state) {
                      final id = state.pathParameters['locationId']!;
                      return LocationListPage(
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
                    const ScrollToTopOnReselect(tab: 3, child: HistoryPage()),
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
          ItemFormPage(
            initialLocationId: state.uri.queryParameters['locationId'],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.quickAdd,
        pageBuilder: (context, state) => _sheetPage(
          state,
          QuickAddPage(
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
            ItemFormPage(key: ValueKey('edit-$id'), itemId: id),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.item,
        builder: (context, state) {
          final id = state.pathParameters['itemId']!;
          return ItemDetailsPage(key: ValueKey(id), itemId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.scan,
        pageBuilder: (context, state) => _sheetPage(state, const ScanPage()),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: AppRoutes.backup,
        builder: (context, state) => const BackupPage(),
      ),
      GoRoute(
        path: AppRoutes.trash,
        builder: (context, state) => const TrashPage(),
      ),
      GoRoute(
        path: AppRoutes.language,
        builder: (context, state) => const LanguageSettingsPage(),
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
