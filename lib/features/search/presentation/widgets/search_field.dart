import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_input.dart';
import '../../../voice/presentation/providers/voice_input_controller.dart';
import '../../../voice/presentation/widgets/voice_input_button.dart';
import '../providers/search_discover_provider.dart';
import '../providers/search_provider.dart';

/// The search box with voice input and a clear button. Submitting a search
/// remembers it as a recent search.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.autofocus,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.read<SearchProvider>();
    final voice = context.read<VoiceInputController>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md + 4),
      child: GlassInput(
        controller: controller,
        focusNode: focusNode,
        autofocus: autofocus,
        textInputAction: TextInputAction.search,
        labelText: l10n.searchItems,
        hintText: l10n.searchHint,
        floatingLabelBehavior: FloatingLabelBehavior.never,
        prefixIcon: const ExcludeSemantics(child: Icon(Icons.search)),
        suffixIconConstraints: const BoxConstraints(
          minHeight: 48,
          minWidth: 48,
        ),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            VoiceInputButton(controller: voice),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) => value.text.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: l10n.clearSearch,
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        controller.clear();
                        provider.clear();
                        focusNode.requestFocus();
                      },
                    ),
            ),
          ],
        ),
        onChanged: provider.updateQuery,
        onSubmitted: (text) {
          provider.searchNow(text);
          context.read<SearchDiscoverProvider>().remember(text);
        },
      ),
    );
  }
}
