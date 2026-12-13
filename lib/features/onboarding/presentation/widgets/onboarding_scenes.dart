import 'package:flutter/material.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/icon_tile.dart';
import '../../../locations/presentation/widgets/nested_address_art.dart';
import 'onboarding_scene_parts.dart';

/// The three onboarding pictures.
enum OnboardingScene { remember, find, space }

/// A small, static picture of the app for one onboarding page, drawn at a
/// fixed size and scaled to fit, so it never overflows and stays sharp.
/// Purely decorative: the page describes it with its own label.
class OnboardingSceneView extends StatelessWidget {
  const OnboardingSceneView({required this.scene, super.key});

  final OnboardingScene scene;

  static const Size _canvas = Size(320, 240);

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: MediaQuery.withNoTextScaling(
          child: FittedBox(
            child: SizedBox.fromSize(
              size: _canvas,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: switch (scene) {
                  OnboardingScene.remember => const _RememberScene(),
                  OnboardingScene.find => const _FindScene(),
                  OnboardingScene.space => const _SpaceScene(),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An item and the nested address it is kept at.
class _RememberScene extends StatelessWidget {
  const _RememberScene();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NestedAddressArt(
          place: l10n.navHome,
          room: l10n.roomBedroom,
          spot: l10n.exampleSpot,
        ),
        const SizedBox(height: 12),
        SceneRow(
          icon: Icons.checkroom_outlined,
          tone: AppTone.violet,
          title: l10n.exampleItemJacket,
          subtitle: '${l10n.roomBedroom} → ${l10n.exampleSpot}',
          trailing: Icons.check_circle_rounded,
          trailingTone: AppTone.success,
        ),
      ],
    );
  }
}

/// A search that has found the item and shows where it is.
class _FindScene extends StatelessWidget {
  const _FindScene();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppSpacing.radiusField - 2),
            border: Border.all(color: colors.primary, width: 1.5),
            boxShadow: [BoxShadow(color: colors.primarySoft, spreadRadius: 4)],
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded, size: 18, color: colors.textSecondary),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  l10n.exampleItemPassport.toLowerCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyLarge,
                ),
              ),
              Container(width: 1.5, height: 18, color: colors.primary),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            ScenePill(l10n.filterAll, selected: true),
            ScenePill(l10n.statLentShort, dot: colors.warning),
            ScenePill(l10n.statMissingShort, dot: colors.error),
          ],
        ),
        const SizedBox(height: 12),
        SceneRow(
          icon: Icons.badge_outlined,
          tone: AppTone.primary,
          title: l10n.exampleItemPassport,
          subtitle: l10n.exampleFindPath,
          trailing: Icons.chevron_right_rounded,
          highlighted: true,
        ),
      ],
    );
  }
}

/// The home overview: counts and the places that hold everything.
class _SpaceScene extends StatelessWidget {
  const _SpaceScene();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            SceneStat(
              Icons.inventory_2_outlined,
              AppTone.primary,
              '24',
              l10n.statItemsShort,
            ),
            const SizedBox(width: 8),
            SceneStat(
              Icons.place_outlined,
              AppTone.success,
              '6',
              l10n.statPlacesShort,
            ),
            const SizedBox(width: 8),
            SceneStat(
              Icons.north_east_rounded,
              AppTone.warning,
              '2',
              l10n.statLentShort,
            ),
            const SizedBox(width: 8),
            SceneStat(
              Icons.help_outline_rounded,
              AppTone.error,
              '1',
              l10n.statMissingShort,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            SceneSpace(
              Icons.bed_outlined,
              AppTone.violet,
              l10n.roomBedroom,
              l10n.spaceSummary(l10n.itemCount(12), l10n.spotCount(3)),
            ),
            const SizedBox(width: 10),
            SceneSpace(
              Icons.garage_outlined,
              AppTone.warning,
              l10n.roomGarage,
              l10n.itemCount(9),
            ),
          ],
        ),
      ],
    );
  }
}
