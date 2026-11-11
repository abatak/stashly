import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/shell/app_shell.dart';
import '../../../../core/accessibility/app_accessibility.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/l10n/localize_failure.dart';
import '../../../../core/state/reload_on_data_changes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_input.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../items/domain/entities/item.dart';
import '../../../items/domain/repositories/item_photo_repository.dart';
import '../../../items/domain/repositories/item_repository.dart';
import '../../../locations/domain/repositories/location_repository.dart';
import '../../../tags/domain/repositories/tag_repository.dart';
import '../../../tags/presentation/widgets/tag_chips.dart';
import '../../../voice/domain/services/speech_service.dart';
import '../../../voice/presentation/providers/voice_input_controller.dart';
import '../../../voice/presentation/widgets/voice_input_button.dart';
import '../../../voice/presentation/widgets/voice_text_field.dart';
import '../providers/search_provider.dart';
import '../widgets/search_result_tile.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({this.initialStatus, super.key});

  /// Opens with this status filter on, e.g. from "Lent out" on home.
  final ItemStatus? initialStatus;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _query = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _query.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) =>
              SearchProvider(
                  context.read<ItemRepository>(),
                  context.read<LocationRepository>(),
                  context.read<TagRepository>(),
                  photos: context.read<ItemPhotoRepository>(),
                )
                ..loadTags()
                ..selectStatus(widget.initialStatus),
        ),
        ChangeNotifierProvider(
          create: (context) {
            final search = context.read<SearchProvider>();
            return VoiceInputController(
              context.read<SpeechService>(),
              kind: SpeechListenKind.search,
              onTextChanged: (text) {
                applyRecognizedText(_query, text);
                search.updateQuery(text);
              },
              onFinalText: (text) {
                applyRecognizedText(_query, text);
                search.searchNow(text);
              },
            );
          },
        ),
      ],
      // Undo after deleting from a result, or a restored backup.
      child: ReloadOnDataChanges(
        onChanged: (context) => context.read<SearchProvider>().refresh(),
        child: Scaffold(
          appBar: AppBar(
            leading: const AppDrawerButton(),
            title: Text(context.l10n.search),
          ),
          body: Column(
            children: [
              // The field lives in the body, not in a fixed-height app bar,
              // so it can grow with large text.
              // A status shortcut from home shows its results first, so the
              // keyboard stays down.
              _SearchField(
                controller: _query,
                focusNode: _focusNode,
                autofocus: widget.initialStatus == null,
              ),
              const Expanded(child: _SearchBody()),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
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
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.sm,
      ),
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
        onSubmitted: provider.searchNow,
      ),
    );
  }
}

class _SearchBody extends StatelessWidget {
  const _SearchBody();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = context.select((SearchProvider p) => p.status);
    final results = context.select((SearchProvider p) => p.results);

    return Column(
      children: [
        AccessibilityLiveRegion(
          searchResultsAnnouncement(
            isIdle: status == SearchStatus.idle,
            isLoading: status == SearchStatus.loading,
            isError: status == SearchStatus.error,
            resultCount: results.length,
            errorMessage: status == SearchStatus.error
                ? localizeMessage(
                    l10n,
                    context.read<SearchProvider>().errorMessage,
                  )
                : null,
            l10n: l10n,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: VoiceListeningBanner(
            controller: context.read<VoiceInputController>(),
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: motionAware(context, AppSpacing.fade),
            child: KeyedSubtree(
              key: ValueKey(_switchKey(status, results)),
              child: _body(context, status, results),
            ),
          ),
        ),
      ],
    );
  }

  /// Keep the result list mounted while a refresh is in flight so the
  /// rows are not rebuilt from scratch on every search.
  static String _switchKey(
    SearchStatus status,
    List<ItemSearchResult> results,
  ) {
    if (results.isNotEmpty) return 'results-${results.length}';
    return '${status.name}-empty';
  }

  Widget _body(
    BuildContext context,
    SearchStatus status,
    List<ItemSearchResult> results,
  ) {
    final l10n = context.l10n;
    final tags = context.select((SearchProvider p) => p.availableTags);
    final selectedTagId = context.select((SearchProvider p) => p.selectedTagId);
    final selectedStatus = context.select(
      (SearchProvider p) => p.selectedStatus,
    );
    final hasFilter = selectedTagId != null || selectedStatus != null;

    final content = switch (status) {
      SearchStatus.idle => StatusMessage(
        icon: Icons.search,
        title: hasFilter ? l10n.noItemsFound : l10n.searchYourItems,
        message: hasFilter
            ? l10n.tryAnotherTagOrSearch
            : l10n.searchYourItemsMessage,
      ),
      SearchStatus.error => StatusMessage(
        icon: Icons.error_outline,
        title: l10n.searchDidNotWork,
        message: localizeMessage(
          l10n,
          context.read<SearchProvider>().errorMessage,
        ),
        actionLabel: l10n.tryAgain,
        onAction: context.read<SearchProvider>().refresh,
        isError: true,
      ),
      SearchStatus.loading when results.isEmpty => AccessibleProgress(
        label: l10n.searching,
      ),
      SearchStatus.ready when results.isEmpty => StatusMessage(
        icon: Icons.search_off,
        title: l10n.noItemsFound,
        message: hasFilter
            ? l10n.tryAnotherTagOrSearch
            : l10n.tryDifferentSearchTerm,
      ),
      SearchStatus.loading || SearchStatus.ready => Column(
        children: [
          if (status == SearchStatus.loading)
            Semantics(
              label: l10n.searching,
              child: const LinearProgressIndicator(),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              itemCount: results.length,
              itemBuilder: (context, index) {
                final result = results[index];
                return SearchResultTile(
                  key: ValueKey(result.item.id),
                  result: result,
                  onTap: () => _openItem(context, result.item.id),
                );
              },
            ),
          ),
        ],
      ),
    };

    final search = context.read<SearchProvider>();
    return Column(
      children: [
        // Sized by its chips, so large text is never clipped.
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            children: [
              for (final status in const [ItemStatus.lent, ItemStatus.missing])
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: TagNameChip(
                    l10n.itemStatus(status.storageValue),
                    hashed: false,
                    selected: selectedStatus == status,
                    onTap: () => search.selectStatus(
                      selectedStatus == status ? null : status,
                    ),
                  ),
                ),
              if (tags.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: TagNameChip(
                    l10n.allTags,
                    hashed: false,
                    selected: selectedTagId == null,
                    onTap: () => context.read<SearchProvider>().selectTag(null),
                  ),
                ),
              for (final tag in tags)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: TagNameChip(
                    tag.name,
                    selected: selectedTagId == tag.id,
                    onTap: () => context.read<SearchProvider>().selectTag(
                      selectedTagId == tag.id ? null : tag.id,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(child: content),
      ],
    );
  }
}

/// The item may be moved, renamed or deleted on its details screen, so the
/// search runs again when the user comes back.
Future<void> _openItem(BuildContext context, String itemId) async {
  await context.push(AppRoutes.itemPath(itemId));
  if (context.mounted) await context.read<SearchProvider>().refresh();
}
