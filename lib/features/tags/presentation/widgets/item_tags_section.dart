import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/errors/localize_failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback_messages.dart';
import '../../data/models/tag.dart';
import '../providers/item_tags_provider.dart';
import 'tag_editor.dart';
import '../../../../core/utils/load_status.dart';

class ItemTagsSection extends StatelessWidget {
  const ItemTagsSection({required this.enabled, super.key});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.read<ItemTagsProvider>();
    final status = context.select((ItemTagsProvider p) => p.status);
    final tags = context.select((ItemTagsProvider p) => p.tags);
    final isBusy = context.select((ItemTagsProvider p) => p.isBusy);
    final canAct = enabled && !isBusy && status == LoadStatus.ready;
    final textTheme = Theme.of(context).textTheme;
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.tags,
          style: textTheme.labelLarge?.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xs),
        switch (status) {
          LoadStatus.loading => Text(
            l10n.loadingEllipsis,
            style: textTheme.bodyLarge,
          ),
          LoadStatus.error => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                provider.errorMessage == null
                    ? l10n.couldNotLoadTags
                    : localizeMessage(l10n, provider.errorMessage),
                style: textTheme.bodyLarge,
              ),
              TextButton(onPressed: provider.load, child: Text(l10n.tryAgain)),
            ],
          ),
          LoadStatus.ready when tags.isEmpty && !canAct => Text(
            l10n.noTagsYet,
            style: textTheme.bodyLarge,
          ),
          LoadStatus.ready => TagEditor(
            names: [for (final tag in tags) tag.name],
            enabled: canAct,
            onAdd: (name) => _add(context, name),
            onRemove: (name) {
              for (final tag in tags) {
                if (tag.name.toLowerCase() == name.toLowerCase()) {
                  _remove(context, tag);
                  return;
                }
              }
            },
          ),
        },
      ],
    );
  }
}

Future<void> _add(BuildContext context, String name) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  final error = await context.read<ItemTagsProvider>().add(name);
  if (error != null) {
    messenger.showMessage(localizeMessage(l10n, error));
  }
}

Future<void> _remove(BuildContext context, Tag tag) async {
  final error = await context.read<ItemTagsProvider>().remove(tag);
  if (error != null && context.mounted) {
    ScaffoldMessenger.of(context)
        .showMessage(localizeMessage(context.l10n, error));
  }
}
