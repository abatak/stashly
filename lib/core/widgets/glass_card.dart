import 'package:flutter/material.dart';

import '../accessibility/app_accessibility.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Translucent surface with a light border.
///
/// Uses a tinted fill rather than [BackdropFilter] so scrolling lists stay
/// smooth. List rows skip the drop shadow; larger surfaces can opt in.
/// Tappable cards shrink slightly while pressed so taps feel physical.
class GlassCard extends StatefulWidget {
  const GlassCard({
    required this.child,
    this.onTap,
    this.padding,
    this.margin,
    this.elevated = true,
    this.semanticLabel,
    this.excludeChildSemantics = false,
    super.key,
  });

  /// Spacing around tiles in location, item and search lists.
  static const listMargin = EdgeInsets.fromLTRB(
    AppSpacing.md,
    AppSpacing.xs,
    AppSpacing.md,
    AppSpacing.xs,
  );

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final bool elevated;
  final String? semanticLabel;
  final bool excludeChildSemantics;

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  /// Only the press animation listens, so a tap never rebuilds the content.
  final ValueNotifier<bool> _pressed = ValueNotifier(false);

  @override
  void dispose() {
    _pressed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(AppSpacing.radiusLg);
    final onTap = widget.onTap;

    final inner = Padding(
      padding: widget.padding ?? EdgeInsets.zero,
      child: widget.child,
    );

    Widget card = Padding(
      padding: widget.margin ?? EdgeInsets.zero,
      child: ValueListenableBuilder<bool>(
        valueListenable: _pressed,
        builder: (context, pressed, child) => AnimatedScale(
          scale: pressed ? AppSpacing.pressedScale : 1,
          duration: motionAware(context, AppSpacing.press),
          curve: Curves.easeOut,
          child: child,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.glassFill,
            borderRadius: radius,
            border: Border.all(color: colors.glassBorder),
            boxShadow: widget.elevated ? colors.glassShadow : const [],
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: onTap == null
                ? inner
                : InkWell(
                    onTap: onTap,
                    onHighlightChanged: (value) => _pressed.value = value,
                    borderRadius: radius,
                    child: inner,
                  ),
          ),
        ),
      ),
    );

    final label = widget.semanticLabel;
    if (label != null) {
      card = Semantics(
        button: onTap != null,
        label: label,
        excludeSemantics: widget.excludeChildSemantics,
        child: card,
      );
    }
    return card;
  }
}

/// Accent glyph used on location, item and search rows.
class GlassLeadingIcon extends StatelessWidget {
  const GlassLeadingIcon(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Icon(icon, color: colors.primary),
        ),
      ),
    );
  }
}
