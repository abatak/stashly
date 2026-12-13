import 'package:flutter/material.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// The two main actions: a wide accent tile to stash an item and a smaller
/// one to scan a label. Both grow with large text instead of clipping.
class HomeActionTiles extends StatelessWidget {
  const HomeActionTiles({
    required this.onStash,
    required this.onScan,
    super.key,
  });

  final VoidCallback onStash;
  final VoidCallback onScan;

  static const double _minHeight = 112;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 2,
            child: _ActionTile(
              icon: Icons.photo_camera_outlined,
              title: l10n.stashAnItem,
              subtitle: l10n.stashAnItemHint,
              background: colors.primary,
              foreground: colors.onPrimary,
              iconBackground: colors.onPrimary.withValues(alpha: 0.16),
              emphasized: true,
              onTap: onStash,
            ),
          ),
          const SizedBox(width: AppSpacing.md - 4),
          Expanded(
            child: _ActionTile(
              icon: Icons.qr_code_scanner_rounded,
              title: l10n.scanLabel,
              subtitle: l10n.scanLabelShort,
              background: colors.surface,
              foreground: colors.textPrimary,
              iconBackground: colors.raised,
              border: colors.line,
              onTap: onScan,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.background,
    required this.foreground,
    required this.iconBackground,
    required this.onTap,
    this.border,
    this.emphasized = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color background;
  final Color foreground;
  final Color iconBackground;
  final Color? border;
  final bool emphasized;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppSpacing.radiusLg + 2);
    final border = this.border;
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: radius,
          border: border == null ? null : Border.all(color: border),
          boxShadow: emphasized ? colors.fabShadow : colors.cardShadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: HomeActionTiles._minHeight,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SizedBox.square(
                      dimension: AppSpacing.iconTile,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: iconBackground,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(icon, size: 21, color: foreground),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md - 4),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                          (emphasized
                                  ? textTheme.titleMedium
                                  : textTheme.titleSmall)
                              ?.copyWith(
                                color: foreground,
                                fontWeight: emphasized
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: emphasized ? foreground : colors.textSecondary,
                        fontWeight: emphasized ? FontWeight.w500 : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
