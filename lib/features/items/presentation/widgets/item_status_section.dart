import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/extensions/date_time_extensions.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/errors/localize_failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../data/models/item.dart';
import '../providers/item_status_provider.dart';
import 'item_status_actions.dart';
import '../../../../core/utils/load_status.dart';

/// Whether the item is in place, lent out or missing, with the matching
/// actions.
class ItemStatusSection extends StatelessWidget {
  const ItemStatusSection({required this.enabled, super.key});

  /// False while the item itself is being changed.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final load = context.select((ItemStatusProvider p) => p.load);
    final item = context.select((ItemStatusProvider p) => p.item);
    final isBusy = context.select((ItemStatusProvider p) => p.isBusy);
    final canAct = enabled && !isBusy && load == LoadStatus.ready;
    final provider = context.read<ItemStatusProvider>();

    final label = Text(
      l10n.statusTitle,
      style: textTheme.labelLarge?.copyWith(color: colors.textSecondary),
    );

    if (load == LoadStatus.error || item == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label,
          const SizedBox(height: AppSpacing.xs),
          Text(
            load == LoadStatus.loading
                ? l10n.loadingEllipsis
                : localizeMessage(l10n, provider.errorMessage),
            style: textTheme.bodyLarge,
          ),
          if (load == LoadStatus.error)
            TextButton(onPressed: provider.reload, child: Text(l10n.tryAgain)),
        ],
      );
    }

    final locale = Localizations.localeOf(context);
    final until = item.lentUntil;
    final overdue =
        until != null &&
        DateUtils.dateOnly(until.toLocal())
            .isBefore(DateUtils.dateOnly(DateTime.now()));
    final (value, tint) = switch (item.status) {
      ItemStatus.inPlace => (
        l10n.itemStatus(item.status.storageValue),
        colors.success,
      ),
      ItemStatus.lent => (
        item.lentTo == null
            ? l10n.itemStatus(item.status.storageValue)
            : l10n.lentToNamed(item.lentTo!),
        colors.warning,
      ),
      ItemStatus.missing => (
        l10n.itemStatus(item.status.storageValue),
        colors.error,
      ),
    };

    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label,
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: tint,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(value, style: textTheme.bodyLarge)),
            ],
          ),
          if (item.status == ItemStatus.lent && until != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                overdue
                    ? l10n.overdueSince(until.toDateLabel(locale: locale))
                    : l10n.lentUntilDate(until.toDateLabel(locale: locale)),
                style: textTheme.bodyMedium?.copyWith(
                  color: overdue ? colors.error : colors.textSecondary,
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              ...switch (item.status) {
                ItemStatus.inPlace => [
                  TextButton.icon(
                    onPressed: canAct ? () => lendItem(context, item) : null,
                    icon: const Icon(Icons.outbox_outlined),
                    label: Text(l10n.lendItem),
                  ),
                  TextButton.icon(
                    onPressed: canAct ? () => markMissing(context, item) : null,
                    icon: const Icon(Icons.help_outline),
                    label: Text(l10n.markMissing),
                  ),
                ],
                ItemStatus.lent => [
                  TextButton.icon(
                    onPressed: canAct
                        ? () => markReturned(context, item)
                        : null,
                    icon: const Icon(Icons.assignment_return_outlined),
                    label: Text(l10n.markReturned),
                  ),
                ],
                ItemStatus.missing => [
                  TextButton.icon(
                    onPressed: canAct ? () => markFound(context, item) : null,
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(l10n.markFound),
                  ),
                ],
              },
            ],
          ),
        ],
      ),
    );
  }
}
