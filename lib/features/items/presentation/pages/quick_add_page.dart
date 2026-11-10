import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/layout/insets.dart';
import '../../../../core/accessibility/app_accessibility.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/l10n/localize_failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../locations/domain/repositories/location_repository.dart';
import '../../../locations/presentation/widgets/location_choice_field.dart';
import '../../../locations/presentation/widgets/location_picker_sheet.dart';
import '../../../reminders/domain/services/reminder_service.dart';
import '../../../reminders/presentation/widgets/reminder_editor.dart';
import '../../../tags/domain/repositories/tag_repository.dart';
import '../../../tags/presentation/widgets/tag_editor.dart';
import '../../../voice/presentation/widgets/voice_text_field.dart';
import '../../domain/repositories/item_repository.dart';
import '../../domain/services/photo_picker.dart';
import '../providers/quick_add_provider.dart';
import '../widgets/item_thumbnail.dart';
import '../widgets/photo_source_sheet.dart';

/// Streamlined item creation: name, location, optional tags, photo and reminder.
class QuickAddPage extends StatelessWidget {
  const QuickAddPage({this.initialLocationId, super.key});

  final String? initialLocationId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => QuickAddProvider(
        context.read<ItemRepository>(),
        context.read<LocationRepository>(),
        context.read<TagRepository>(),
        context.read<PhotoPicker>(),
        context.read<ReminderService>(),
        initialLocationId: initialLocationId,
      )..load(),
      child: const _QuickAddView(),
    );
  }
}

class _QuickAddView extends StatelessWidget {
  const _QuickAddView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.read<QuickAddProvider>();
    final status = context.select((QuickAddProvider p) => p.status);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.addItem)),
      body: switch (status) {
        QuickAddStatus.loading => AccessibleProgress(label: l10n.loading),
        QuickAddStatus.error => StatusMessage(
          icon: Icons.error_outline,
          title: l10n.couldNotStartNewItem,
          message: localizeMessage(l10n, provider.errorMessage),
          actionLabel: l10n.tryAgain,
          onAction: provider.load,
          isError: true,
        ),
        QuickAddStatus.ready => const _QuickAddForm(),
      },
    );
  }
}

class _QuickAddForm extends StatefulWidget {
  const _QuickAddForm();

  @override
  State<_QuickAddForm> createState() => _QuickAddFormState();
}

class _QuickAddFormState extends State<_QuickAddForm> {
  late final QuickAddProvider _provider = context.read<QuickAddProvider>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _notes = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _chooseLocation() async {
    final path = await showLocationPicker(
      context,
      initialLocationId: _provider.selectedLocation?.id,
    );
    if (path != null) _provider.selectLocation(path);
  }

  Future<void> _choosePhoto() async {
    final source = await showPhotoSourceSheet(
      context,
      title: context.l10n.addPhoto,
    );
    if (source == null) return;
    final error = await _provider.pickPhoto(source);
    if (error != null && mounted) {
      setState(() => _errorText = error);
    }
  }

  Future<void> _chooseReminder() async {
    final draft = await showReminderEditor(context);
    if (draft != null) {
      _provider.setReminder(
        scheduledAt: draft.scheduledAt,
        message: draft.message,
      );
    }
  }

  Future<void> _save() async {
    setState(() => _errorText = null);
    final error = await _provider.save(name: _name.text, notes: _notes.text);
    if (!mounted) return;
    if (error == null) {
      context.pop(true);
    } else {
      setState(() => _errorText = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isSaving = context.select((QuickAddProvider p) => p.isSaving);
    final locationPath = context.select((QuickAddProvider p) => p.locationPath);
    final tagNames = context.select((QuickAddProvider p) => p.tagNames);
    final hasPhoto = context.select((QuickAddProvider p) => p.hasPhoto);
    final pickedPhoto = context.select(
      (QuickAddProvider p) => p.pickedPhotoPath,
    );
    final reminderAt = context.select((QuickAddProvider p) => p.reminderAt);
    final errorText = _errorText;
    final colors = AppColors.of(context);

    return ListView(
      padding: pageScrollPadding(context),
      children: [
        VoiceTextField(
          controller: _name,
          autofocus: true,
          enabled: !isSaving,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          labelText: l10n.whatIsIt,
          hintText: l10n.itemNameHint,
        ),
        const SizedBox(height: AppSpacing.lg),
        LocationChoiceField(
          labelText: l10n.whereIsIt,
          path: locationPath,
          enabled: !isSaving,
          onTap: _chooseLocation,
        ),
        const SizedBox(height: AppSpacing.lg),
        VoiceTextField(
          controller: _notes,
          enabled: !isSaving,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          labelText: l10n.notesOptional,
          hintText: l10n.notesHint,
        ),
        const SizedBox(height: AppSpacing.lg),
        TagEditor(
          names: tagNames,
          enabled: !isSaving,
          onAdd: _provider.addTag,
          onRemove: _provider.removeTag,
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            if (pickedPhoto != null) ...[
              // Preview of the picked photo; the item does not exist yet,
              // so there is no hero tag to share.
              ItemThumbnail(itemId: 'quick-add-preview', file: pickedPhoto),
              const SizedBox(width: AppSpacing.sm),
            ],
            Expanded(
              child: OutlinedButton.icon(
                onPressed: isSaving ? null : _choosePhoto,
                icon: Icon(
                  hasPhoto
                      ? Icons.check_circle_outline
                      : Icons.add_a_photo_outlined,
                ),
                label: Text(hasPhoto ? l10n.photoAdded : l10n.addPhoto),
              ),
            ),
            if (hasPhoto) ...[
              const SizedBox(width: AppSpacing.sm),
              IconButton(
                tooltip: l10n.removePhoto,
                onPressed: isSaving ? null : _provider.clearPhoto,
                icon: const Icon(Icons.close),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: isSaving ? null : _chooseReminder,
                icon: Icon(
                  reminderAt == null
                      ? Icons.add_alert_outlined
                      : Icons.notifications_active_outlined,
                ),
                label: Text(
                  reminderAt == null
                      ? l10n.addReminder
                      : describeReminderTime(context, reminderAt),
                ),
              ),
            ),
            if (reminderAt != null) ...[
              const SizedBox(width: AppSpacing.sm),
              IconButton(
                tooltip: l10n.removeReminder,
                onPressed: isSaving ? null : _provider.clearReminder,
                icon: const Icon(Icons.close),
              ),
            ],
          ],
        ),
        if (errorText != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            localizeMessage(l10n, errorText),
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: colors.error),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        GlassButton(
          onPressed: isSaving ? null : _save,
          child: Text(l10n.saveItem),
        ),
      ],
    );
  }
}
