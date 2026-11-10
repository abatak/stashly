import 'package:flutter/material.dart';

import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/l10n/localize_failure.dart';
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
  String? _errorText;
  bool _isSaving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final error = await widget.onSubmit(_controller.text);
    if (!mounted) return;

    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isSaving = false;
        _errorText = error;
      });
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
          child: TextField(
            controller: _controller,
            autofocus: true,
            enabled: !_isSaving,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: l10n.name,
              hintText: l10n.locationNameHint,
              errorText: _errorText == null
                  ? null
                  : localizeMessage(l10n, _errorText),
            ),
            onSubmitted: (_) => _submit(),
          ),
        ),
      ),
      actions: [
        AdaptiveDialogAction(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        AdaptiveDialogAction(
          isDefault: true,
          onPressed: _isSaving ? null : _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
