import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/insets.dart';
import '../../../../core/accessibility/app_accessibility.dart';
import '../../../../core/formatting/date_formatting.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/l10n/localize_failure.dart';
import '../../../../core/state/data_changes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/confirm_delete_dialog.dart';
import '../../../../core/widgets/feedback_messages.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../locations/domain/repositories/location_repository.dart';
import '../../../locations/domain/location_path_format.dart';
import '../../../locations/presentation/widgets/location_picker_sheet.dart';
import '../../../reminders/domain/services/reminder_service.dart';
import '../../../reminders/presentation/providers/item_reminder_provider.dart';
import '../../../reminders/presentation/widgets/item_reminder_section.dart';
import '../../../tags/domain/repositories/tag_repository.dart';
import '../../../tags/presentation/providers/item_tags_provider.dart';
import '../../../tags/presentation/widgets/item_tags_section.dart';
import '../../../trash/presentation/restore_from_trash.dart';
import '../../domain/entities/item.dart';
import '../../domain/item_share_text.dart';
import '../../domain/repositories/item_repository.dart';
import '../../domain/services/item_share.dart';
import '../../domain/services/photo_picker.dart';
import '../providers/item_details_provider.dart';
import '../widgets/item_photo_section.dart';
import '../widgets/photo_source_sheet.dart';

/// Shows one item and lets the user edit, move or delete it.
/// Pops with true when the item was deleted.
class ItemDetailsPage extends StatelessWidget {
  const ItemDetailsPage({required this.itemId, super.key});

  final String itemId;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) => ItemDetailsProvider(
            context.read<ItemRepository>(),
            context.read<LocationRepository>(),
            context.read<PhotoPicker>(),
            context.read<ReminderService>(),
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
    final canAct = status == ItemDetailsStatus.ready && !isBusy;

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
            ItemDetailsStatus.loading => AccessibleProgress(
              label: l10n.loading,
            ),
            ItemDetailsStatus.error => StatusMessage(
              icon: Icons.error_outline,
              title: l10n.couldNotLoadThisItem,
              message: localizeMessage(l10n, provider.errorMessage),
              actionLabel: l10n.tryAgain,
              onAction: provider.load,
              isError: true,
            ),
            ItemDetailsStatus.ready => _ItemDetailsBody(
              item: item!,
              canAct: canAct,
            ),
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
            itemName: item.name,
            locationDescription: spokenPath(
              locationPath.map((location) => location.name),
            ),
            enabled: canAct,
            onChoosePhoto: () => _choosePhoto(context),
            onRemovePhoto: () => _removePhoto(context),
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
          GlassCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                _DetailSection(
                  label: l10n.added,
                  value: formatDate(item.createdAt, locale: locale),
                ),
                if (item.updatedAt != item.createdAt)
                  _DetailSection(
                    label: l10n.lastUpdated,
                    value: formatDate(item.updatedAt, locale: locale),
                  ),
              ],
            ),
          ),
        ],
      ),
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

Future<void> _shareItem(BuildContext context) async {
  final details = context.read<ItemDetailsProvider>();
  final item = details.item;
  if (item == null) return;
  final tags = context.read<ItemTagsProvider>().tags;
  final l10n = context.l10n;
  final text = formatItemShareText(
    name: item.name,
    locationPath: formatLocationPath(details.locationPath),
    notes: item.notes,
    tagNames: tags.map((tag) => tag.name),
    locationLabel: l10n.shareLocationLabel,
    notesLabel: l10n.shareNotesLabel,
  );
  try {
    await context.read<ItemShare>().share(text);
  } on Object {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showMessage(l10n.couldNotShareItem);
    }
  }
}

Future<void> _editItem(BuildContext context) async {
  final provider = context.read<ItemDetailsProvider>();
  final saved = await context.push<bool>(
    AppRoutes.editItemPath(provider.itemId),
  );
  if (saved ?? false) await provider.load();
}

Future<void> _moveItem(BuildContext context) async {
  final provider = context.read<ItemDetailsProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;

  final path = await showLocationPicker(
    context,
    initialLocationId: provider.item?.locationId,
  );
  if (path == null || path.last.id == provider.item?.locationId) return;

  final error = await provider.moveTo(path);
  messenger.showMessage(
    error != null
        ? localizeMessage(l10n, error)
        : l10n.movedToNamed(path.last.name),
  );
}

Future<void> _choosePhoto(BuildContext context) async {
  final provider = context.read<ItemDetailsProvider>();
  final messenger = ScaffoldMessenger.of(context);

  final l10n = context.l10n;
  final source = await showPhotoSourceSheet(
    context,
    title: provider.item?.photoPath == null ? l10n.addPhoto : l10n.changePhoto,
  );
  if (source == null) return;

  final error = await provider.pickPhoto(source);
  if (error != null) messenger.showMessage(localizeMessage(l10n, error));
}

Future<void> _removePhoto(BuildContext context) async {
  final provider = context.read<ItemDetailsProvider>();
  final messenger = ScaffoldMessenger.of(context);

  final l10n = context.l10n;
  final confirmed = await showConfirmDeleteDialog(
    context,
    title: l10n.removePhotoTitle,
    message: l10n.removePhotoMessage,
    confirmLabel: l10n.remove,
  );
  if (!confirmed) return;

  final error = await provider.removePhoto();
  messenger.showMessage(
    error != null ? localizeMessage(l10n, error) : l10n.photoRemoved,
  );
}

Future<void> _deleteItem(BuildContext context) async {
  final provider = context.read<ItemDetailsProvider>();
  final messenger = ScaffoldMessenger.of(context);
  // The page closes after deleting, so Undo talks to the repository and
  // service directly instead of this page's provider.
  final items = context.read<ItemRepository>();
  final reminders = context.read<ReminderService>();
  final changes = context.read<DataChanges>();
  final item = provider.item;
  if (item == null) return;

  final l10n = context.l10n;
  final confirmed = await showConfirmDeleteDialog(
    context,
    title: l10n.deleteNamed(item.name),
    message: l10n.deleteItemMessage,
  );
  if (!confirmed) return;

  final error = await provider.delete();
  if (error != null) {
    messenger.showMessage(localizeMessage(l10n, error));
    return;
  }
  messenger.showUndoMessage(
    l10n.movedToTrashNamed(item.name),
    undoLabel: l10n.undo,
    onUndo: () => restoreFromTrash(
      items: items,
      reminders: reminders,
      changes: changes,
      messenger: messenger,
      itemId: item.id,
      successMessage: l10n.restoredNamed(item.name),
      localize: (message) => localizeMessage(l10n, message),
    ),
  );
  if (context.mounted) context.pop(true);
}
