import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/widgets/glass_input.dart';
import '../../data/datasources/speech_service.dart';
import '../providers/voice_input_controller.dart';
import 'voice_input_button.dart';

void applyRecognizedText(TextEditingController controller, String text) {
  controller.value = TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );
}

/// A [GlassInput] with a microphone that writes recognized speech into
/// [controller]. Keyboard input stays available.
class VoiceTextField extends StatefulWidget {
  const VoiceTextField({
    required this.controller,
    this.focusNode,
    this.labelText,
    this.hintText,
    this.prefixIcon,
    this.trailing,
    this.enabled = true,
    this.autofocus = false,
    this.minLines,
    this.maxLines = 1,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.listenKind = SpeechListenKind.dictation,
    this.submitOnFinal = false,
    this.floatingLabelBehavior,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? labelText;
  final String? hintText;
  final Widget? prefixIcon;
  final Widget? trailing;
  final bool enabled;
  final bool autofocus;
  final int? minLines;
  final int? maxLines;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final SpeechListenKind listenKind;
  final bool submitOnFinal;
  final FloatingLabelBehavior? floatingLabelBehavior;

  @override
  State<VoiceTextField> createState() => _VoiceTextFieldState();
}

class _VoiceTextFieldState extends State<VoiceTextField> {
  late final VoiceInputController _voice;

  @override
  void initState() {
    super.initState();
    _voice = VoiceInputController(
      context.read<SpeechService>(),
      kind: widget.listenKind,
      onTextChanged: _apply,
      onFinalText: _onFinal,
    );
  }

  @override
  void dispose() {
    _voice.dispose();
    super.dispose();
  }

  void _apply(String text) {
    applyRecognizedText(widget.controller, text);
    widget.onChanged?.call(text);
  }

  void _onFinal(String text) {
    _apply(text);
    if (widget.submitOnFinal) widget.onSubmitted?.call(text);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassInput(
          controller: widget.controller,
          focusNode: widget.focusNode,
          labelText: widget.labelText,
          hintText: widget.hintText,
          prefixIcon: widget.prefixIcon == null
              ? null
              : ExcludeSemantics(child: widget.prefixIcon!),
          enabled: widget.enabled,
          autofocus: widget.autofocus,
          minLines: widget.minLines,
          maxLines: widget.maxLines,
          textCapitalization: widget.textCapitalization,
          textInputAction: widget.textInputAction,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          floatingLabelBehavior: widget.floatingLabelBehavior,
          suffixIconConstraints: const BoxConstraints(
            minHeight: 48,
            minWidth: 48,
          ),
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              VoiceInputButton(controller: _voice, enabled: widget.enabled),
              if (widget.trailing != null) widget.trailing!,
            ],
          ),
        ),
        VoiceListeningBanner(controller: _voice),
      ],
    );
  }
}
