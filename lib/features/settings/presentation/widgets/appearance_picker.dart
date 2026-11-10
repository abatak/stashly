import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/theme_transition.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../domain/theme_preference.dart';
import '../providers/theme_settings_provider.dart';

/// System / Light / Dark as preview cards. Switching between a light and a
/// dark look plays a circular reveal from the tapped card.
class AppearancePicker extends StatelessWidget {
  const AppearancePicker({super.key});

  /// Narrowest card, at 1x text, that still reads well side by side.
  static const double _minCardWidth = 96;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final selected = context.select((ThemeSettingsProvider p) => p.preference);
    final options = [
      (ThemePreference.system, l10n.themeSystem, l10n.themeSystemSubtitle),
      (ThemePreference.light, l10n.themeLight, l10n.themeLightSubtitle),
      (ThemePreference.dark, l10n.themeDark, l10n.themeDarkSubtitle),
    ];
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cardWidth =
              (constraints.maxWidth - AppSpacing.sm * 2) / options.length;
          final compact = cardWidth >= _minCardWidth * textScale;
          final cards = [
            for (final (value, title, subtitle) in options)
              _ThemeOption(
                preference: value,
                title: title,
                subtitle: subtitle,
                selected: value == selected,
                compact: compact,
              ),
          ];
          if (!compact) {
            return Column(
              children: [
                for (final card in cards)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: card,
                  ),
              ],
            );
          }
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, card) in cards.indexed) ...[
                  if (index > 0) const SizedBox(width: AppSpacing.sm),
                  Expanded(child: card),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ThemeOption extends StatefulWidget {
  const _ThemeOption({
    required this.preference,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.compact,
  });

  final ThemePreference preference;
  final String title;
  final String subtitle;
  final bool selected;

  /// Card above its label (side by side) instead of a full-width row.
  final bool compact;

  @override
  State<_ThemeOption> createState() => _ThemeOptionState();
}

class _ThemeOptionState extends State<_ThemeOption> {
  Offset? _tapPosition;

  void _choose() {
    final provider = context.read<ThemeSettingsProvider>();
    final value = widget.preference;
    if (value == provider.preference) return;
    unawaited(HapticFeedback.selectionClick());

    void change() => unawaited(provider.setPreference(value));

    final platformDark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    bool looksDark(ThemePreference p) => switch (p) {
      ThemePreference.system => platformDark,
      ThemePreference.light => false,
      ThemePreference.dark => true,
    };
    final transition = ThemeTransition.maybeOf(context);
    if (transition == null ||
        looksDark(value) == looksDark(provider.preference)) {
      change();
      return;
    }
    final box = context.findRenderObject()! as RenderBox;
    final origin =
        _tapPosition ?? box.localToGlobal(box.size.center(Offset.zero));
    unawaited(transition.run(origin: origin, change: change));
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppSpacing.radiusLg);
    final preview = _ThemePreview(preference: widget.preference);
    final check = AnimatedOpacity(
      opacity: widget.selected ? 1 : 0,
      duration: AppSpacing.fade,
      child: Icon(
        Icons.check_circle_rounded,
        size: AppSpacing.iconSm,
        color: colors.primary,
      ),
    );
    final title = Text(
      widget.title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: widget.compact ? TextAlign.center : TextAlign.start,
      style: textTheme.titleSmall,
    );

    return Semantics(
      button: true,
      selected: widget.selected,
      inMutuallyExclusiveGroup: true,
      label: widget.title,
      hint: widget.subtitle,
      excludeSemantics: true,
      child: Listener(
        onPointerDown: (event) => _tapPosition = event.position,
        child: AnimatedContainer(
          duration: AppSpacing.fade,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: widget.selected ? colors.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: GlassCard(
            elevated: false,
            onTap: _choose,
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: widget.compact
                ? Column(
                    children: [
                      AspectRatio(aspectRatio: 0.82, child: preview),
                      const SizedBox(height: AppSpacing.sm),
                      title,
                      const SizedBox(height: AppSpacing.xs),
                      check,
                    ],
                  )
                : Row(
                    children: [
                      SizedBox(width: 56, height: 68, child: preview),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            title,
                            Text(
                              widget.subtitle,
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      check,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// A miniature screen in the light or dark palette; System shows both,
/// split diagonally.
class _ThemePreview extends StatelessWidget {
  const _ThemePreview({required this.preference});

  final ThemePreference preference;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSpacing.radiusMd);
    // Drawn at one fixed size and scaled, so it looks the same in the small
    // row layout and in the larger card layout.
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: radius,
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: _previewWidth,
            height: _previewHeight,
            child: switch (preference) {
              ThemePreference.light => const _MiniScreen(AppColors.light),
              ThemePreference.dark => const _MiniScreen(AppColors.dark),
              ThemePreference.system => const Stack(
                fit: StackFit.expand,
                children: [
                  _MiniScreen(AppColors.light),
                  ClipPath(
                    clipper: _DiagonalClipper(),
                    child: _MiniScreen(AppColors.dark),
                  ),
                ],
              ),
            },
          ),
        ),
      ),
    );
  }
}

const double _previewWidth = 82;
const double _previewHeight = 100;

class _MiniScreen extends StatelessWidget {
  const _MiniScreen(this.palette);

  final AppColors palette;

  @override
  Widget build(BuildContext context) {
    Widget bar(double widthFactor, Color color, double height) =>
        FractionallySizedBox(
          widthFactor: widthFactor,
          alignment: AlignmentDirectional.centerStart,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(height),
            ),
          ),
        );

    return DecoratedBox(
      decoration: BoxDecoration(gradient: palette.canvasGradient),
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: palette.canvasGlowGradient),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              bar(0.55, palette.textPrimary, 5),
              const SizedBox(height: AppSpacing.sm),
              for (var i = 0; i < 2; i++) ...[
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: palette.glassFill,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: palette.glassBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: palette.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(child: bar(0.8, palette.textSecondary, 3)),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              const Spacer(),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Container(
                  width: 18,
                  height: 10,
                  decoration: BoxDecoration(
                    color: palette.primary,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Keeps the lower-right half, for the split System preview.
class _DiagonalClipper extends CustomClipper<Path> {
  const _DiagonalClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(size.width, 0)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(_DiagonalClipper oldClipper) => false;
}
