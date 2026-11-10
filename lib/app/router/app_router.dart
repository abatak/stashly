import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/home/presentation/pages/home_page.dart';
import '../../features/backup/presentation/pages/backup_page.dart';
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
import 'app_routes.dart';

/// All navigation for Stashly is declared here.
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
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: AppRoutes.location,
        // Keyed by id so moving between two locations (for example from a
        // scanned label) builds fresh state instead of reusing the old one.
        builder: (context, state) {
          final id = state.pathParameters['locationId']!;
          return LocationListPage(key: ValueKey(id), locationId: id);
        },
      ),
      // Must stay before AppRoutes.item so "new" is not read as an item id.
      GoRoute(
        path: AppRoutes.newItem,
        builder: (context, state) => ItemFormPage(
          initialLocationId: state.uri.queryParameters['locationId'],
        ),
      ),
      GoRoute(
        path: AppRoutes.quickAdd,
        builder: (context, state) => QuickAddPage(
          initialLocationId: state.uri.queryParameters['locationId'],
        ),
      ),
      GoRoute(
        path: AppRoutes.editItem,
        builder: (context, state) {
          final id = state.pathParameters['itemId']!;
          return ItemFormPage(key: ValueKey('edit-$id'), itemId: id);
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
        path: AppRoutes.search,
        builder: (context, state) {
          // Only lent/missing are filters; anything else opens plain search.
          final status = ItemStatus.parse(state.uri.queryParameters['status']);
          return SearchPage(
            initialStatus: status == ItemStatus.inPlace ? null : status,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.scan,
        builder: (context, state) => const ScanPage(),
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
