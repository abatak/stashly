import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/accessibility/app_accessibility.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/l10n/localize_failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/status_message.dart';
import '../providers/home_overview_provider.dart';
import 'home_stat_cards.dart';

/// "Your space": item, location and reminder counts.
class HomeOverviewSection extends StatelessWidget {
  const HomeOverviewSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = context.select((HomeOverviewProvider p) => p.status);
    if (status == HomeOverviewStatus.loading) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: AccessibleProgress(label: l10n.loading),
      );
    }
    if (status == HomeOverviewStatus.error) {
      final provider = context.read<HomeOverviewProvider>();
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: StatusMessage(
          icon: Icons.error_outline,
          title: l10n.couldNotLoadYourSpace,
          message: localizeMessage(l10n, provider.errorMessage),
          actionLabel: l10n.tryAgain,
          onAction: provider.load,
          isError: true,
        ),
      );
    }

    final items = context.select((HomeOverviewProvider p) => p.itemCount);
    final locations = context.select(
      (HomeOverviewProvider p) => p.locationCount,
    );
    final reminders = context.select(
      (HomeOverviewProvider p) => p.reminderCount,
    );
    final textTheme = Theme.of(context).textTheme;
    final colors = AppColors.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(l10n.yourSpace, style: textTheme.titleMedium),
          ),
          const SizedBox(height: AppSpacing.sm),
          HomeStatCards(
            stats: [
              (Icons.inventory_2_outlined, '$items', l10n.statItems(items)),
              (
                Icons.place_outlined,
                '$locations',
                l10n.statLocations(locations),
              ),
              (
                Icons.notifications_none_outlined,
                '$reminders',
                l10n.statReminders(reminders),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.activeRemindersOnly,
            style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
