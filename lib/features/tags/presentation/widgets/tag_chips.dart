import 'package:flutter/material.dart';

import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/tag.dart';

class TagNameChip extends StatelessWidget {
  const TagNameChip(
    this.name, {
    this.selected = false,
    this.hashed = true,
    this.onTap,
    this.onDeleted,
    super.key,
  });

  final String name;
  final bool selected;
  final bool hashed;
  final VoidCallback? onTap;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final label = !hashed || name.startsWith('#') ? name : '#$name';
    final side = BorderSide(
      color: selected ? colors.primary : AppColors.of(context).glassBorder,
    );
    final removeTooltip = onDeleted == null ? null : l10n.removeTagNamed(name);

    if (onTap == null) {
      return Chip(
        label: Text(label),
        onDeleted: onDeleted,
        deleteButtonTooltipMessage: removeTooltip,
        visualDensity: VisualDensity.compact,
        side: side,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      );
    }

    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onTap == null ? null : (_) => onTap!(),
      onDeleted: onDeleted,
      deleteButtonTooltipMessage: removeTooltip,
      visualDensity: VisualDensity.compact,
      selectedColor: colors.primary.withValues(alpha: 0.18),
      side: side,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
    );
  }
}

class TagNameWrap extends StatelessWidget {
  const TagNameWrap(this.names, {super.key});

  final Iterable<String> names;

  @override
  Widget build(BuildContext context) {
    final tags = names.toList();
    if (tags.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [for (final name in tags) TagNameChip(name)],
    );
  }
}

class TagListWrap extends StatelessWidget {
  const TagListWrap(this.tags, {super.key});

  final List<Tag> tags;

  @override
  Widget build(BuildContext context) =>
      TagNameWrap(tags.map((tag) => tag.name));
}
