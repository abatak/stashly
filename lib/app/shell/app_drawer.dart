import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/glass_card.dart';
import '../router/app_routes.dart';

/// Side menu with the screens that are not tabs: settings, trash, history.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          children: [
            const _DrawerHeader(),
            const SizedBox(height: AppSpacing.md),
            _DrawerEntry(
              icon: Icons.history_rounded,
              label: l10n.historyTitle,
              route: AppRoutes.history,
            ),
            _DrawerEntry(
              icon: Icons.delete_outline_rounded,
              label: l10n.trash,
              route: AppRoutes.trash,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Divider(),
            ),
            _DrawerEntry(
              icon: Icons.settings_outlined,
              label: l10n.settings,
              route: AppRoutes.settings,
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [colors.primary, colors.secondary],
                ),
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                boxShadow: colors.glassShadow,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Icon(Icons.inventory_2_rounded, color: colors.onPrimary),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Semantics(
            header: true,
            child: Text(context.l10n.appTitle, style: textTheme.headlineSmall),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            context.l10n.homeTagline,
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _DrawerEntry extends StatelessWidget {
  const _DrawerEntry({
    required this.icon,
    required this.label,
    required this.route,
  });

  final IconData icon;
  final String label;
  final String route;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs / 2,
      ),
      child: ListTile(
        leading: GlassLeadingIcon(icon),
        title: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          final router = GoRouter.of(context);
          Scaffold.of(context).closeDrawer();
          router.push(route);
        },
      ),
    );
  }
}
