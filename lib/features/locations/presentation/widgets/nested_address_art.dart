import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// A place, a room inside it and a spot inside the room, drawn as nested
/// boxes: what an item's address looks like. Decorative.
class NestedAddressArt extends StatelessWidget {
  const NestedAddressArt({
    required this.place,
    required this.room,
    required this.spot,
    super.key,
  });

  final String place;
  final String room;
  final String spot;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final label = textTheme.labelMedium;
    Text line(String text, Color color, {FontWeight? weight}) => Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: label?.copyWith(color: color, fontWeight: weight),
    );

    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        decoration: BoxDecoration(
          color: colors.raised,
          borderRadius: BorderRadius.circular(AppSpacing.radiusTile),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.home_outlined,
                  size: 14,
                  color: colors.textSecondary,
                ),
                const SizedBox(width: 6),
                Flexible(child: line(place, colors.textSecondary)),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  line(room, colors.violet),
                  const SizedBox(height: 6),
                  Container(
                    constraints: const BoxConstraints(minHeight: 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colors.primarySoft,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: colors.primary),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: line(
                            spot,
                            colors.primary,
                            weight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        for (final opacity in const [1.0, 0.6, 0.3]) ...[
                          const SizedBox(width: 4),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: colors.primary.withValues(alpha: opacity),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: const SizedBox.square(dimension: 18),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
