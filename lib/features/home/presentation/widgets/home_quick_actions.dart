import 'package:flutter/material.dart';

import '../../../../core/accessibility/app_accessibility.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_card.dart';

/// One tile of the home menu.
class HomeAction {
  const HomeAction({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

/// The home menu: a grid of shortcut tiles, two per row on phones and
/// three on wider screens. Tiles in a row share the tallest tile's height,
/// so long translations and large text grow the row instead of overflowing.
class HomeQuickActions extends StatelessWidget {
  const HomeQuickActions({required this.actions, super.key});

  final List<HomeAction> actions;

  /// Width from which three tiles fit side by side.
  static const double _threeColumnWidth = 600;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= _threeColumnWidth ? 3 : 2;
        return Column(
          children: [
            for (var start = 0; start < actions.length; start += columns)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = start; i < start + columns; i++) ...[
                        if (i > start) const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: i < actions.length
                              ? _ActionTile(action: actions[i], index: i)
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ActionTile extends StatefulWidget {
  const _ActionTile({required this.action, required this.index});

  final HomeAction action;

  /// Position in the grid, for a short staggered entrance.
  final int index;

  @override
  State<_ActionTile> createState() => _ActionTileState();
}

class _ActionTileState extends State<_ActionTile> {
  /// Flips after the first frame to play the entrance; only the animation
  /// wrappers listen, so the tile itself is built once.
  final ValueNotifier<bool> _shown = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _shown.value = true;
    });
  }

  @override
  void dispose() {
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final action = widget.action;
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final duration = motionAware(
      context,
      AppSpacing.fade + AppSpacing.press * widget.index,
    );

    return ValueListenableBuilder<bool>(
      valueListenable: _shown,
      builder: (context, shown, child) => AnimatedSlide(
        offset: shown ? Offset.zero : const Offset(0, 0.08),
        duration: duration,
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: shown ? 1 : 0,
          duration: duration,
          curve: Curves.easeOut,
          child: child,
        ),
      ),
      child: GlassCard(
        onTap: action.onTap,
        semanticLabel: '${action.title}. ${action.subtitle}',
        excludeChildSemantics: true,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    action.color.withValues(alpha: 0.22),
                    action.color.withValues(alpha: 0.08),
                  ],
                ),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Icon(action.icon, color: action.color),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              action.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.xs / 2),
            Text(
              action.subtitle,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
