import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/utils/insets.dart';
import '../../../../core/utils/app_accessibility.dart';
import '../../../../core/extensions/date_time_extensions.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/errors/localize_failure.dart';
import '../../../../core/services/data_changes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/confirm_delete_dialog.dart';
import '../../../../core/widgets/feedback_messages.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../locations/data/repositories/location_repository.dart';
import '../../../locations/data/models/location_path_format.dart';
import '../../../locations/presentation/widgets/location_picker_sheet.dart';
import '../../../reminders/data/repositories/reminder_service.dart';
import '../../../reminders/presentation/providers/item_reminder_provider.dart';
import '../../../reminders/presentation/widgets/item_reminder_section.dart';
import '../../../tags/data/repositories/tag_repository.dart';
import '../../../tags/presentation/providers/item_tags_provider.dart';
import '../../../tags/presentation/widgets/item_tags_section.dart';
import '../../../trash/presentation/widgets/restore_from_trash.dart';
import '../../data/models/item.dart';
import '../../data/models/item_share_text.dart';
import '../../data/repositories/item_photo_repository.dart';
import '../../data/repositories/item_repository.dart';
import '../../data/repositories/item_status_repository.dart';
import '../../data/datasources/item_share.dart';
import '../../data/datasources/photo_picker.dart';
import '../providers/item_details_provider.dart';
import '../providers/item_gallery_provider.dart';
import '../providers/item_status_provider.dart';
import '../widgets/item_history_section.dart';
import '../widgets/item_photo_section.dart';
import '../widgets/item_status_section.dart';
import '../widgets/photo_source_sheet.dart';
import '../../../../core/utils/load_status.dart';
import '../../../../core/widgets/accessible_progress.dart';

part 'item_details_actions.dart';

/// Shows one item and lets the user edit, move or delete it.
/// Pops with true when the item was deleted.
class ItemDetailsScreen extends StatelessWidget {
  const ItemDetailsScreen({required this.itemId, super.key});

  final String itemId;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) => ItemDetailsProvider(
            context.read<ItemRepository>(),
            context.read<LocationRepository>(),
            context.read<ReminderService>(),
            itemId: itemId,
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (context) => ItemGalleryProvider(
            context.read<ItemPhotoRepository>(),
            context.read<PhotoPicker>(),
            itemId: itemId,
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (context) => ItemReminderProvider(
            context.read<ReminderService>(),
            itemId: itemId,
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              ItemTagsProvider(context.read<TagRepository>(), itemId: itemId)
                ..load(),
        ),
        ChangeNotifierProvider(
          create: (context) => ItemStatusProvider(
            context.read<ItemStatusRepository>(),
            context.read<ItemRepository>(),
            itemId: itemId,
          )..reload(),
        ),
      ],
      child: const _ItemDetailsView(),
    );
  }
}

class _ItemDetailsView extends StatelessWidget {
  const _ItemDetailsView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.read<ItemDetailsProvider>();
    final status = context.select((ItemDetailsProvider p) => p.status);
    final item = context.select((ItemDetailsProvider p) => p.item);
    final isBusy = context.select((ItemDetailsProvider p) => p.isBusy);
    final canAct = status == LoadStatus.ready && !isBusy;

    return Scaffold(
      appBar: AppBar(
        title: Text(item?.name ?? l10n.item),
        actions: [
          Semantics(
            button: true,
            enabled: canAct,
            label: item == null ? l10n.shareItem : l10n.shareNamed(item.name),
            excludeSemantics: true,
            child: IconButton(
              tooltip: l10n.shareItem,
              icon: const Icon(Icons.ios_share_outlined),
              onPressed: canAct ? () => _shareItem(context) : null,
            ),
          ),
          Semantics(
            button: true,
            enabled: canAct,
            label: item == null ? l10n.editItem : l10n.editNamed(item.name),
            excludeSemantics: true,
            child: IconButton(
              tooltip: l10n.editItem,
              icon: const Icon(Icons.edit_outlined),
              onPressed: canAct ? () => _editItem(context) : null,
            ),
          ),
          Semantics(
            button: true,
            enabled: canAct,
            label: item == null
                ? l10n.deleteItem
                : l10n.deleteNamedAction(item.name),
            excludeSemantics: true,
            child: IconButton(
              tooltip: l10n.deleteItem,
              icon: const Icon(Icons.delete_outline),
              onPressed: canAct ? () => _deleteItem(context) : null,
            ),
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: motionAware(context, AppSpacing.fade),
        child: KeyedSubtree(
          key: ValueKey(status),
          child: switch (status) {
            LoadStatus.loading => AccessibleProgress(label: l10n.loading),
            LoadStatus.error => StatusMessage(
              icon: Icons.error_outline,
              title: l10n.couldNotLoadThisItem,
              message: localizeMessage(l10n, provider.errorMessage),
              actionLabel: l10n.tryAgain,
              onAction: provider.load,
              isError: true,
            ),
            LoadStatus.ready => _ItemDetailsBody(item: item!, canAct: canAct),
          },
        ),
      ),
    );
  }
}

class _ItemDetailsBody extends StatelessWidget {
  const _ItemDetailsBody({required this.item, required this.canAct});

  final Item item;
  final bool canAct;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final locationPath = context.select(
      (ItemDetailsProvider p) => p.locationPath,
    );
    final notes = item.notes;

    return SingleChildScrollView(
      padding: pageScrollPadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ItemPhotoSection(
            itemId: item.id,
            itemName: item.name,
            locationDescription: spokenPath(
              locationPath.map((location) => location.name),
            ),
            enabled: canAct,
            onAddPhoto: () => _addPhoto(context),
            onRemovePhoto: (photoId) => _removePhoto(context, photoId),
            onMakeCover: (photoId) => _makeCover(context, photoId),
          ),
          GlassCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _DetailSection(
              label: l10n.location,
              value: formatLocationPath(locationPath),
              spokenValue: spokenPath(
                locationPath.map((location) => location.name),
              ),
              action: Semantics(
                button: true,
                enabled: canAct,
                label: l10n.moveNamed(item.name),
                excludeSemantics: true,
                child: TextButton.icon(
                  onPressed: canAct ? () => _moveItem(context) : null,
                  icon: const Icon(Icons.drive_file_move_outline),
                  label: Text(l10n.move),
                ),
              ),
            ),
          ),
          GlassCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: ItemStatusSection(enabled: canAct),
          ),
          GlassCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: ItemTagsSection(enabled: canAct),
          ),
          GlassCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: ItemReminderSection(enabled: canAct),
          ),
          if (notes != null)
            GlassCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _DetailSection(label: l10n.notes, value: notes),
            ),
          const _HistoryCard(),
          GlassCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                _DetailSection(
                  label: l10n.added,
                  value: item.createdAt.toDateLabel(locale: locale),
                ),
                if (item.updatedAt != item.createdAt)
                  _DetailSection(
                    label: l10n.lastUpdated,
                    value: item.updatedAt.toDateLabel(locale: locale),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Hidden until the history has something to show.
class _HistoryCard extends StatelessWidget {
  const _HistoryCard();

  @override
  Widget build(BuildContext context) {
    final isEmpty = context.select((ItemStatusProvider p) => p.history.isEmpty);
    if (isEmpty) return const SizedBox.shrink();
    return const GlassCard(
      padding: EdgeInsets.all(AppSpacing.md),
      margin: EdgeInsets.only(bottom: AppSpacing.sm),
      child: ItemHistorySection(),
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({
    required this.label,
    required this.value,
    this.spokenValue,
    this.action,
  });

  final String label;
  final String value;
  final String? spokenValue;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final action = this.action;
    final spoken = spokenValue ?? value;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Semantics(
              label: l10n.detailLabelValue(label, spoken),
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: textTheme.labelLarge?.copyWith(
                      color: AppColors.of(context).textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(value, style: textTheme.bodyLarge),
                ],
              ),
            ),
          ),
          if (action != null)
            Flexible(
              child: Align(
                alignment: AlignmentDirectional.topEnd,
                child: action,
              ),
            ),
        ],
      ),
    );
  }
}
