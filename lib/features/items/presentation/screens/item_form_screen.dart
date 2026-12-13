import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/utils/insets.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/errors/localize_failure.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/form_error_text.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../locations/data/repositories/location_repository.dart';
import '../../../locations/presentation/widgets/location_choice_field.dart';
import '../../../locations/presentation/widgets/location_picker_sheet.dart';
import '../../../voice/presentation/widgets/voice_text_field.dart';
import '../../data/repositories/item_repository.dart';
import '../providers/item_form_provider.dart';
import '../../../../core/utils/load_status.dart';
import '../../../../core/widgets/accessible_progress.dart';

/// Adds a new item (optionally preselecting [initialLocationId]) or edits
/// the item with [itemId]. Pops with true after saving.
class ItemFormScreen extends StatelessWidget {
  const ItemFormScreen({this.itemId, this.initialLocationId, super.key});

  final String? itemId;
  final String? initialLocationId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ItemFormProvider(
        context.read<ItemRepository>(),
        context.read<LocationRepository>(),
        itemId: itemId,
        initialLocationId: initialLocationId,
      )..load(),
      child: const _ItemFormView(),
    );
  }
}

class _ItemFormView extends StatelessWidget {
  const _ItemFormView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.read<ItemFormProvider>();
    final status = context.select((ItemFormProvider p) => p.status);

    return Scaffold(
      appBar: AppBar(
        title: Text(provider.isEditing ? l10n.editItem : l10n.newItem),
      ),
      body: switch (status) {
        LoadStatus.loading => AccessibleProgress(label: l10n.loading),
        LoadStatus.error => StatusMessage(
          icon: Icons.error_outline,
          title: l10n.couldNotOpenThisItem,
          message: localizeMessage(l10n, provider.errorMessage),
          actionLabel: l10n.tryAgain,
          onAction: provider.load,
          isError: true,
        ),
        LoadStatus.ready => const _ItemForm(),
      },
    );
  }
}

class _ItemForm extends StatefulWidget {
  const _ItemForm();

  @override
  State<_ItemForm> createState() => _ItemFormState();
}

class _ItemFormState extends State<_ItemForm> {
  late final ItemFormProvider _provider = context.read<ItemFormProvider>();
  late final TextEditingController _nameController = TextEditingController(
    text: _provider.existingItem?.name,
  );
  late final TextEditingController _notesController = TextEditingController(
    text: _provider.existingItem?.notes,
  );

  /// The last save error; only [FormErrorText] listens.
  final ValueNotifier<String?> _errorText = ValueNotifier(null);

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    _errorText.dispose();
    super.dispose();
  }

  Future<void> _chooseLocation() async {
    final path = await showLocationPicker(
      context,
      initialLocationId: _provider.selectedLocation?.id,
    );
    if (path != null) _provider.selectLocation(path);
  }

  Future<void> _save() async {
    _errorText.value = null;
    final error = await _provider.save(
      name: _nameController.text,
      notes: _notesController.text,
    );
    if (!mounted) return;
    if (error == null) {
      context.pop(true);
    } else {
      _errorText.value = error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isSaving = context.select((ItemFormProvider p) => p.isSaving);
    final locationPath = context.select((ItemFormProvider p) => p.locationPath);

    return ListView(
      padding: pageScrollPadding(context),
      children: [
        VoiceTextField(
          controller: _nameController,
          autofocus: !_provider.isEditing,
          enabled: !isSaving,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          labelText: l10n.itemName,
          hintText: l10n.itemNameHint,
        ),
        const SizedBox(height: AppSpacing.lg),
        LocationChoiceField(
          labelText: l10n.location,
          path: locationPath,
          enabled: !isSaving,
          onTap: _chooseLocation,
        ),
        const SizedBox(height: AppSpacing.lg),
        VoiceTextField(
          controller: _notesController,
          enabled: !isSaving,
          minLines: 2,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          labelText: l10n.notesOptional,
          hintText: l10n.notesHint,
        ),
        FormErrorText(error: _errorText),
        const SizedBox(height: AppSpacing.lg),
        GlassButton(
          onPressed: isSaving ? null : _save,
          child: Text(_provider.isEditing ? l10n.saveChanges : l10n.saveItem),
        ),
      ],
    );
  }
}
