import 'package:flutter/material.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/errors/localize_failure.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/adaptive_dialog_action.dart';

/// Asks for a location name and keeps the dialog open until [onSubmit]
/// succeeds. [onSubmit] returns null on success or a user-facing error.
///
/// Resolves to true when the name was saved.
Future<bool> showLocationNameDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required Future<String?> Function(String name) onSubmit,
  String initialName = '',
}) async {
  final saved = await showAdaptiveDialog<bool>(
    context: context,
    builder: (_) => _LocationNameDialog(
      title: title,
      confirmLabel: confirmLabel,
      initialName: initialName,
      onSubmit: onSubmit,
    ),
  );
  return saved ?? false;
}

class _LocationNameDialog extends StatefulWidget {
  const _LocationNameDialog({
    required this.title,
    required this.confirmLabel,
    required this.initialName,
    required this.onSubmit,
  });

  final String title;
  final String confirmLabel;
  final String initialName;
  final Future<String?> Function(String name) onSubmit;

  @override
  State<_LocationNameDialog> createState() => _LocationNameDialogState();
}

class _LocationNameDialogState extends State<_LocationNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );

  /// Whether a save is running, and the last error to show under the field.
  final ValueNotifier<({bool saving, String? error})> _state = ValueNotifier((
    saving: false,
    error: null,
  ));

  @override
  void dispose() {
    _controller.dispose();
    _state.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_state.value.saving) return;
    _state.value = (saving: true, error: null);

    final error = await widget.onSubmit(_controller.text);
    if (!mounted) return;

    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      _state.value = (saving: false, error: error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog.adaptive(
      title: Text(widget.title),
      // The Cupertino dialog has no Material ancestor for the text field.
      content: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: EdgeInsets.only(
            top: usesCupertino(context) ? AppSpacing.sm : 0,
          ),
          child: ValueListenableBuilder(
            valueListenable: _state,
            builder: (context, state, _) => TextField(
              controller: _controller,
              autofocus: true,
              enabled: !state.saving,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: l10n.name,
                hintText: l10n.locationNameHint,
                errorText: state.error == null
                    ? null
                    : localizeMessage(l10n, state.error),
              ),
              onSubmitted: (_) => _submit(),
            ),
          ),
        ),
      ),
      actions: [
        ValueListenableBuilder(
          valueListenable: _state,
          builder: (context, state, _) => AdaptiveDialogAction(
            onPressed: state.saving
                ? null
                : () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
        ),
        ValueListenableBuilder(
          valueListenable: _state,
          builder: (context, state, _) => AdaptiveDialogAction(
            isDefault: true,
            onPressed: state.saving ? null : _submit,
            child: Text(widget.confirmLabel),
          ),
        ),
      ],
    );
  }
}
