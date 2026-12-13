import 'package:flutter/material.dart';

import '../../../../core/utils/app_accessibility.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// "Looks like: Shoe · Bag", from the picked photo. Tapping a name uses it
/// as the item name. Takes no space when there are no suggestions.
class NameSuggestions extends StatelessWidget {
  const NameSuggestions({required this.names, required this.onPick, super.key});

  final List<String> names;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return AnimatedSize(
      duration: motionAware(context, AppSpacing.fade),
      alignment: Alignment.topCenter,
      child: names.isEmpty
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome_outlined,
                        size: AppSpacing.iconSm,
                        color: colors.primary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        l10n.looksLike,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: colors.textSecondary),
                      ),
                    ],
                  ),
                  for (final name in names)
                    ActionChip(
                      label: Text(name),
                      tooltip: l10n.useAsName(name),
                      onPressed: () => onPick(name),
                    ),
                ],
              ),
            ),
    );
  }
}
