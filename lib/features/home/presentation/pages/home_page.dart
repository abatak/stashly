import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/formatting/date_formatting.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/layout/insets.dart';
import '../../../../core/state/reload_on_data_changes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../../core/widgets/icon_tile.dart';
import '../../../../core/widgets/page_sections.dart';
import '../../../items/domain/repositories/item_photo_repository.dart';
import '../../../items/domain/repositories/item_repository.dart';
import '../../../items/domain/repositories/item_status_repository.dart';
import '../../../locations/domain/repositories/location_repository.dart';
import '../../../tags/domain/repositories/tag_repository.dart';
import '../providers/home_overview_provider.dart';
import '../widgets/home_action_tiles.dart';
import '../widgets/home_overview_section.dart';
import '../widgets/home_recent_section.dart';
import '../widgets/home_spaces_section.dart';

/// The Home tab: greeting, search, the two main actions, counts, places
/// and the latest items.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => HomeOverviewProvider(
        context.read<ItemRepository>(),
        context.read<LocationRepository>(),
        context.read<TagRepository>(),
        status: context.read<ItemStatusRepository>(),
        photos: context.read<ItemPhotoRepository>(),
      )..load(),
      child: ReloadOnDataChanges(
        onChanged: (context) => context.read<HomeOverviewProvider>().load(),
        child: const _HomeView(),
      ),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  static const double _gap = AppSpacing.lg - 2;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final now = DateTime.now();
    final greeting = now.hour < 12
        ? l10n.greetingMorning
        : now.hour < 18
        ? l10n.greetingAfternoon
        : l10n.greetingEvening;

    Widget padded(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md + 4),
      child: child,
    );

    return Scaffold(
      body: SingleChildScrollView(
        padding: pageScrollPadding(context, horizontal: 0, top: 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TabHeader(
              overline: formatWeekdayDate(
                now,
                locale: Localizations.localeOf(context),
              ),
              title: greeting,
              actions: [
                SquareIconButton(
                  icon: Icons.settings_outlined,
                  tooltip: l10n.settingsTooltip,
                  tone: AppTone.primary,
                  circle: true,
                  onPressed: () => context.push(AppRoutes.settings),
                ),
              ],
            ),
            const SizedBox(height: _gap),
            padded(
              GlassSearchBar(
                hintText: l10n.homeSearchHint,
                onTap: () => context.go(AppRoutes.search),
                trailing: SquareIconButton(
                  icon: Icons.qr_code_scanner_rounded,
                  tooltip: l10n.scanLabel,
                  tone: AppTone.primary,
                  onPressed: () => _push(context, AppRoutes.scan),
                ),
              ),
            ),
            const SizedBox(height: _gap),
            padded(
              HomeActionTiles(
                onStash: () => _push(context, AppRoutes.quickAdd),
                onScan: () => _push(context, AppRoutes.scan),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            padded(const HomeOverviewSection()),
            const SizedBox(height: _gap),
            HomeSpacesSection(
              horizontalPadding: AppSpacing.md + 4,
              onSeeAll: () => context.go(AppRoutes.locations),
              onOpen: (location) =>
                  context.go(AppRoutes.locationPath(location.id)),
            ),
            const SizedBox(height: _gap),
            padded(
              HomeRecentSection(
                onQuickAdd: () => _push(context, AppRoutes.quickAdd),
                onShowHistory: () => context.go(AppRoutes.history),
                onOpenItem: (item) =>
                    _push(context, AppRoutes.itemPath(item.id)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens a full-screen page; counts and recent items may change there.
Future<void> _push(BuildContext context, String route) async {
  await context.push(route);
  if (context.mounted) await context.read<HomeOverviewProvider>().load();
}
