import 'package:flutter/material.dart';

import '../extensions/app_l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Primary action with a short press scale.
class GlassButton extends StatelessWidget {
  const GlassButton({
    required this.onPressed,
    required this.child,
    this.expand = true,
    super.key,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final button = FilledButton(onPressed: onPressed, child: child);
    if (!expand) return button;
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: double.infinity,
        minHeight: AppSpacing.buttonHeight,
      ),
      child: button,
    );
  }
}

/// A row that looks like a search field and opens search, with an
/// optional button inside its end (for example "scan a label").
class GlassSearchBar extends StatelessWidget {
  const GlassSearchBar({
    required this.onTap,
    this.hintText,
    this.trailing,
    super.key,
  });

  final VoidCallback onTap;
  final String? hintText;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final hint = hintText ?? context.l10n.searchHint;
    final l10n = context.l10n;
    final radius = BorderRadius.circular(AppSpacing.radiusField);

    final field = Semantics(
      button: true,
      label: l10n.searchItems,
      hint: hint,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              const SizedBox(width: AppSpacing.md),
              Icon(Icons.search, size: 20, color: colors.textSecondary),
              const SizedBox(width: AppSpacing.md - 4),
              Expanded(
                child: Text(
                  hint,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: colors.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );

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
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.searchBarHeight,
          ),
          child: Row(
            children: [
              Expanded(child: field),
              if (trailing case final trailing?)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs + 1,
                  ),
                  child: trailing,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
