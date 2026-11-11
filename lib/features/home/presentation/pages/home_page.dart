import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/shell/app_shell.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/layout/insets.dart';
import '../../../../core/state/reload_on_data_changes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../items/domain/entities/item.dart';
import '../../../items/domain/repositories/item_photo_repository.dart';
import '../../../items/domain/repositories/item_repository.dart';
import '../../../items/domain/repositories/item_status_repository.dart';
import '../../../labels/presentation/widgets/scan_label_button.dart';
import '../../../locations/domain/repositories/location_repository.dart';
import '../../../reminders/domain/repositories/reminder_repository.dart';
import '../../../tags/domain/repositories/tag_repository.dart';
import '../providers/home_overview_provider.dart';
import '../widgets/home_overview_section.dart';
import '../widgets/home_quick_actions.dart';
import '../widgets/home_recent_section.dart';

/// The Home tab: greeting, search, the shortcut menu, counts and the
/// latest items.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => HomeOverviewProvider(
        context.read<ItemRepository>(),
        context.read<LocationRepository>(),
        context.read<ReminderRepository>(),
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        leading: const AppDrawerButton(),
        title: Text(l10n.appTitle),
      ),
      body: SingleChildScrollView(
        padding: pageScrollPadding(context, horizontal: 0, top: 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Greeting(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.lg,
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: GlassSearchBar(
                        onTap: () => context.go(AppRoutes.search),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ScanLabelButton(
                      onTap: () => _push(context, AppRoutes.scan),
                    ),
                  ],
                ),
              ),
            ),
            const _QuickActions(),
            const HomeOverviewSection(),
            HomeRecentSection(
              onQuickAdd: () => _push(context, AppRoutes.quickAdd),
              onOpenItem: (item) => _push(context, AppRoutes.itemPath(item.id)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? l10n.greetingMorning
        : hour < 18
        ? l10n.greetingAfternoon
        : l10n.greetingEvening;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(greeting, style: textTheme.headlineSmall),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.homeTagline,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.of(context).textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final locations = context.select(
      (HomeOverviewProvider p) => p.locationCount,
    );
    final lent = context.select((HomeOverviewProvider p) => p.lentCount);
    final missing = context.select((HomeOverviewProvider p) => p.missingCount);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(l10n.quickActions, style: textTheme.titleMedium),
          ),
          const SizedBox(height: AppSpacing.sm),
          HomeQuickActions(
            actions: [
              HomeAction(
                icon: Icons.add_box_outlined,
                color: colors.primary,
                title: l10n.addItem,
                subtitle: l10n.quickAddHint,
                onTap: () => _push(context, AppRoutes.quickAdd),
              ),
              HomeAction(
                icon: Icons.qr_code_scanner_rounded,
                color: colors.secondary,
                title: l10n.scanLabel,
                subtitle: l10n.scanLabelHint,
                onTap: () => _push(context, AppRoutes.scan),
              ),
              HomeAction(
                icon: Icons.place_outlined,
                color: colors.success,
                title: l10n.locations,
                subtitle: l10n.placeCount(locations),
                onTap: () => context.go(AppRoutes.locations),
              ),
              HomeAction(
                icon: Icons.outbox_outlined,
                color: colors.warning,
                title: l10n.itemStatus(ItemStatus.lent.storageValue),
                subtitle: l10n.itemCount(lent),
                onTap: () => context.go(
                  AppRoutes.searchPath(status: ItemStatus.lent.storageValue),
                ),
              ),
              HomeAction(
                icon: Icons.help_outline_rounded,
                color: colors.error,
                title: l10n.itemStatus(ItemStatus.missing.storageValue),
                subtitle: l10n.itemCount(missing),
                onTap: () => context.go(
                  AppRoutes.searchPath(status: ItemStatus.missing.storageValue),
                ),
              ),
              HomeAction(
                icon: Icons.history_rounded,
                color: colors.primary,
                title: l10n.historyTitle,
                subtitle: l10n.historyHint,
                onTap: () => _push(context, AppRoutes.history),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

/// Opens a full-screen page; counts and recent items may change there.
Future<void> _push(BuildContext context, String route) async {
  await context.push(route);
  if (context.mounted) await context.read<HomeOverviewProvider>().load();
}
