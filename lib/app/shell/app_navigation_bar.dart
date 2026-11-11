import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/accessibility/app_accessibility.dart';
import '../../core/l10n/app_l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// The floating bar: Home, Search, the central "stash an item" button,
/// Places and History.
///
/// Tab labels are capped at a moderate text scale, as tab bars do on both
/// platforms; the bar keeps its height and every label stays on one line.
class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar({
    required this.selectedIndex,
    required this.onSelected,
    required this.onStash,
    super.key,
  });

  /// Index of the selected tab: 0 Home, 1 Search, 2 Places, 3 History.
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// The central button: add an item.
  final VoidCallback onStash;

  static const double _maxLabelScale = 1.3;

  /// The central button, for tests in any language.
  static const Key stashKey = ValueKey('stash-an-item');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;

    Widget tab(int index, IconData icon, IconData selectedIcon, String label) {
      return Expanded(
        child: _NavTab(
          icon: icon,
          selectedIcon: selectedIcon,
          label: label,
          selected: selectedIndex == index,
          onTap: () => onSelected(index),
        ),
      );
    }

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxLabelScale,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.navMargin,
          0,
          AppSpacing.navMargin,
          bottom > 0 ? bottom : AppSpacing.navMargin,
        ),
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          child: Container(
            height: AppSpacing.navHeight,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            decoration: BoxDecoration(
              color: colors.navFill,
              borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
              border: Border.all(color: colors.line),
              boxShadow: colors.navShadow,
            ),
            child: Row(
              children: [
                tab(0, Icons.home_outlined, Icons.home_rounded, l10n.navHome),
                tab(
                  1,
                  Icons.search_rounded,
                  Icons.search_rounded,
                  l10n.navSearch,
                ),
                Expanded(
                  child: _StashButton(key: stashKey, onTap: onStash),
                ),
                tab(
                  2,
                  Icons.place_outlined,
                  Icons.place_rounded,
                  l10n.navPlaces,
                ),
                tab(
                  3,
                  Icons.history_rounded,
                  Icons.history_rounded,
                  l10n.navHistory,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final color = selected ? colors.primary : colors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: () {
          unawaited(HapticFeedback.selectionClick());
          onTap();
        },
        radius: AppSpacing.navHeight / 2,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: motionAware(context, AppSpacing.fade),
              width: AppSpacing.touchTarget,
              height: 28,
              decoration: BoxDecoration(
                color: selected ? colors.primarySoft : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                selected ? selectedIcon : icon,
                size: 21,
                color: color,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StashButton extends StatelessWidget {
  const _StashButton({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final label = context.l10n.stashAnItem;
    return Center(
      child: Tooltip(
        message: label,
        child: Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(19),
              boxShadow: colors.fabShadow,
            ),
            child: Material(
              color: colors.primary,
              borderRadius: BorderRadius.circular(19),
              child: InkWell(
                borderRadius: BorderRadius.circular(19),
                onTap: onTap,
                child: SizedBox.square(
                  dimension: AppSpacing.navCenterButton,
                  child: Icon(
                    Icons.add_rounded,
                    size: 26,
                    color: colors.onPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
