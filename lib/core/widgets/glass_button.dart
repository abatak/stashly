import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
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

/// A glass-styled row that looks like a search field and opens search.
class GlassSearchBar extends StatelessWidget {
  const GlassSearchBar({required this.onTap, this.hintText, super.key});

  final VoidCallback onTap;
  final String? hintText;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hint = hintText ?? context.l10n.searchHint;
    final l10n = context.l10n;

    return Semantics(
      button: true,
      label: l10n.searchItems,
      hint: hint,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          child: Ink(
            decoration: BoxDecoration(
              color: Theme.of(context).inputDecorationTheme.fillColor,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.searchBarHeight,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Row(
                  children: [
                    const SizedBox(width: AppSpacing.md),
                    Icon(Icons.search, color: colors.onSurfaceVariant),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        hint,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyLarge
                            ?.copyWith(color: colors.onSurfaceVariant),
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
