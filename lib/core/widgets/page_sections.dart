import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

export 'square_icon_button.dart';

/// The large title at the top of a tab (Home, Search, Places, History),
/// with an optional line above or below it and buttons at the end.
class TabHeader extends StatelessWidget {
  const TabHeader({
    required this.title,
    this.overline,
    this.subtitle,
    this.actions = const [],
    super.key,
  });

  final String title;

  /// Small text above the title, e.g. today's date.
  final String? overline;

  /// Small text below the title.
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final small = textTheme.bodySmall?.copyWith(
      color: colors.textSecondary,
      fontWeight: FontWeight.w500,
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md + AppSpacing.xs,
        MediaQuery.paddingOf(context).top + AppSpacing.md,
        AppSpacing.md + AppSpacing.xs,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (overline case final overline?) Text(overline, style: small),
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.headlineMedium,
                  ),
                ),
                if (subtitle case final subtitle?)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(subtitle, style: small),
                  ),
              ],
            ),
          ),
          for (final action in actions) ...[
            const SizedBox(width: AppSpacing.sm),
            action,
          ],
        ],
      ),
    );
  }
}

/// A section title with an optional text link at the end ("See all").
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {this.actionLabel, this.onAction, super.key});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;
    final title = Semantics(
      header: true,
      child: Text(this.title, style: Theme.of(context).textTheme.titleMedium),
    );
    if (label == null) return Row(children: [Expanded(child: title)]);
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          Expanded(child: title),
          // At the end, and never more than half the row, so long
          // translations at large text sizes are cut rather than overflow.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
            child: TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                minimumSize: const Size(
                  AppSpacing.touchTarget,
                  AppSpacing.touchTarget,
                ),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              ),
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
      ),
    );
  }
}

/// One card holding several rows, separated by hairlines.
class GroupedCard extends StatelessWidget {
  const GroupedCard({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(AppSpacing.radiusLg);
    return DecoratedBox(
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0) const Divider(height: 1),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// A row in a [GroupedCard]: leading tile, title, subtitle and an optional
/// trailing widget.
class GroupedRow extends StatelessWidget {
  const GroupedRow({
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.semanticLabel,
    super.key,
  });

  final Widget leading;
  final String title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Read instead of the row's text, when it says more than the text.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final row = InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md - 2,
          vertical: AppSpacing.md - 4,
        ),
        child: Row(
          children: [
            leading,
            const SizedBox(width: AppSpacing.md - 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall,
                  ),
                  if (subtitle case final subtitle?) ...[
                    const SizedBox(height: 3),
                    subtitle,
                  ],
                ],
              ),
            ),
            if (trailing case final trailing?) ...[
              const SizedBox(width: AppSpacing.sm),
              trailing,
            ],
          ],
        ),
      ),
    );
    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: row,
    );
  }
}
