import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/icon_tile.dart';
import '../../../../core/widgets/page_sections.dart';
import '../../../locations/data/models/location.dart';
import '../../../locations/data/models/location_summary.dart';
import '../../../locations/presentation/widgets/room_templates.dart';
import '../providers/home_overview_provider.dart';
import '../../../../core/utils/load_status.dart';

/// The top-level places as a row of cards that scrolls sideways, or a
/// nudge to add the first one.
class HomeSpacesSection extends StatelessWidget {
  const HomeSpacesSection({
    required this.horizontalPadding,
    required this.onSeeAll,
    required this.onOpen,
    super.key,
  });

  final double horizontalPadding;
  final VoidCallback onSeeAll;
  final ValueChanged<Location> onOpen;

  static const double _cardWidth = 140;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spaces = context.select((HomeOverviewProvider p) => p.spaces);
    final status = context.select((HomeOverviewProvider p) => p.status);
    if (status != LoadStatus.ready) return const SizedBox.shrink();
    final width =
        _cardWidth * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.4);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: SectionHeader(
            l10n.yourSpaces,
            actionLabel: spaces.isEmpty ? null : l10n.seeAll,
            onAction: onSeeAll,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (spaces.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: _SpaceCard(
              icon: Icons.add_location_alt_outlined,
              tone: AppTone.primary,
              title: l10n.addFirstPlace,
              subtitle: l10n.addFirstPlaceHint,
              onTap: onSeeAll,
            ),
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, space) in spaces.indexed) ...[
                    if (index > 0) const SizedBox(width: AppSpacing.md - 4),
                    SizedBox(width: width, child: _card(context, space, index)),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _card(BuildContext context, LocationSummary space, int index) {
    final l10n = context.l10n;
    final (icon, tone) = placeStyle(space.location.name, l10n, index);
    final items = l10n.itemCount(space.itemCount);
    return _SpaceCard(
      key: ValueKey(space.location.id),
      icon: icon,
      tone: tone,
      title: space.location.name,
      subtitle: space.childCount == 0
          ? items
          : l10n.spaceSummary(items, l10n.spotCount(space.childCount)),
      onTap: () => onOpen(space.location),
    );
  }
}

class _SpaceCard extends StatelessWidget {
  const _SpaceCard({
    required this.icon,
    required this.tone,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final AppTone tone;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppSpacing.radiusLg);
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: radius,
          border: Border.all(color: colors.line),
          boxShadow: colors.cardShadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md - 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconTile(icon, tone: tone, size: 38),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
