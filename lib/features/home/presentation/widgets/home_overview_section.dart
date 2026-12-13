import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/errors/localize_failure.dart';
import '../../../../core/widgets/icon_tile.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../items/data/models/item.dart';
import '../providers/home_overview_provider.dart';
import 'home_stat_cards.dart';
import '../../../../core/utils/load_status.dart';
import '../../../../core/widgets/accessible_progress.dart';

/// Item, place, lent and missing counts; each opens the matching list.
class HomeOverviewSection extends StatelessWidget {
  const HomeOverviewSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = context.select((HomeOverviewProvider p) => p.status);
    if (status == LoadStatus.loading) {
      return AccessibleProgress(label: l10n.loading);
    }
    if (status == LoadStatus.error) {
      final provider = context.read<HomeOverviewProvider>();
      return StatusMessage(
        icon: Icons.error_outline,
        title: l10n.couldNotLoadYourSpace,
        message: localizeMessage(l10n, provider.errorMessage),
        actionLabel: l10n.tryAgain,
        onAction: provider.load,
        isError: true,
      );
    }

    final items = context.select((HomeOverviewProvider p) => p.itemCount);
    final places = context.select((HomeOverviewProvider p) => p.locationCount);
    final lent = context.select((HomeOverviewProvider p) => p.lentCount);
    final missing = context.select((HomeOverviewProvider p) => p.missingCount);
    void search(ItemStatus status) =>
        context.go(AppRoutes.searchPath(status: status.storageValue));

    return HomeStatCards(
      stats: [
        HomeStat(
          icon: Icons.inventory_2_outlined,
          tone: AppTone.primary,
          value: items,
          label: l10n.statItemsShort,
          semanticLabel: l10n.itemCount(items),
          onTap: () => context.go(AppRoutes.search),
        ),
        HomeStat(
          icon: Icons.place_outlined,
          tone: AppTone.success,
          value: places,
          label: l10n.statPlacesShort,
          semanticLabel: l10n.placeCount(places),
          onTap: () => context.go(AppRoutes.locations),
        ),
        HomeStat(
          icon: Icons.north_east_rounded,
          tone: AppTone.warning,
          value: lent,
          label: l10n.statLentShort,
          onTap: () => search(ItemStatus.lent),
        ),
        HomeStat(
          icon: Icons.help_outline_rounded,
          tone: AppTone.error,
          value: missing,
          label: l10n.statMissingShort,
          onTap: () => search(ItemStatus.missing),
        ),
      ],
    );
  }
}
