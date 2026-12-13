import 'package:flutter/material.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../voice/data/datasources/speech_service.dart';
import '../../../voice/presentation/widgets/voice_text_field.dart';
import 'tag_chips.dart';

/// Selected tag names plus a field to add another.
class TagEditor extends StatefulWidget {
  const TagEditor({
    required this.names,
    required this.onAdd,
    required this.onRemove,
    this.enabled = true,
    super.key,
  });

  final List<String> names;
  final ValueChanged<String> onAdd;
  final ValueChanged<String> onRemove;
  final bool enabled;

  @override
  State<TagEditor> createState() => _TagEditorState();
}

class _TagEditorState extends State<TagEditor> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    widget.onAdd(_controller.text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.names.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (final name in widget.names)
                  TagNameChip(
                    name,
                    selected: true,
                    onDeleted: widget.enabled
                        ? () => widget.onRemove(name)
                        : null,
                  ),
              ],
            ),
          ),
        VoiceTextField(
          controller: _controller,
          enabled: widget.enabled,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          listenKind: SpeechListenKind.search,
          labelText: l10n.addTag,
          hintText: l10n.addTagHint,
          prefixIcon: const Icon(Icons.sell_outlined),
          onSubmitted: (_) => _submit(),
          trailing: IconButton(
            tooltip: l10n.addTag,
            onPressed: widget.enabled ? _submit : null,
            icon: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }
}
