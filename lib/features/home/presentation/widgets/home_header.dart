import 'package:flutter/material.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// The top of the Home tab: the Stashly icon in the middle and [trailing]
/// (the settings button) at the end.
class HomeHeader extends StatelessWidget {
  const HomeHeader({required this.trailing, this.onIconTap, super.key});

  /// The launcher icon, also used here as the app's mark.
  static const String iconAsset = 'assets/icon/stashly_icon.png';

  static const double _iconSize = AppSpacing.iconLg;

  final Widget trailing;

  /// Tapping the icon opens the About dialog.
  final VoidCallback? onIconTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final icon = Semantics(
      button: true,
      label: context.l10n.aboutApp,
      excludeSemantics: true,
      onTap: onIconTap,
      child: GestureDetector(
        onTap: onIconTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            boxShadow: colors.cardShadow,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            child: Image.asset(
              iconAsset,
              width: _iconSize,
              height: _iconSize,
              // Decoded at the size shown, not the full 1024 px.
              cacheWidth: (_iconSize * dpr).round(),
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md + AppSpacing.xs,
        MediaQuery.paddingOf(context).top + AppSpacing.md,
        AppSpacing.md + AppSpacing.xs,
        0,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          icon,
          Align(alignment: AlignmentDirectional.centerEnd, child: trailing),
        ],
      ),
    );
  }
}
