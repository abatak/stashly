import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/utils/app_accessibility.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/errors/localize_failure.dart';
import '../../../../core/widgets/reload_on_data_changes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/page_sections.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../items/data/models/item.dart';
import '../../../items/data/repositories/item_photo_repository.dart';
import '../../../items/data/repositories/item_repository.dart';
import '../../../locations/data/repositories/location_repository.dart';
import '../../../tags/data/repositories/tag_repository.dart';
import '../../../voice/data/datasources/speech_service.dart';
import '../../../voice/presentation/providers/voice_input_controller.dart';
import '../../../voice/presentation/widgets/voice_input_button.dart';
import '../../../voice/presentation/widgets/voice_text_field.dart';
import '../../data/repositories/recent_search_repository.dart';
import '../providers/search_discover_provider.dart';
import '../providers/search_provider.dart';
import '../widgets/search_discover_view.dart';
import '../widgets/search_field.dart';
import '../widgets/search_filter_bar.dart';
import '../widgets/search_result_tile.dart';
import '../../../../core/widgets/accessible_progress.dart';
import '../widgets/search_announcement.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({this.initialStatus, this.initialQuery, super.key});

  /// Searched for at once, for example from a voice assistant
  /// (stashly://open/search?q=passport).
  final String? initialQuery;

  /// Opens with this status filter on, e.g. from "Lent out" on home.
  final ItemStatus? initialStatus;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  /// Below this much height (a short screen with the keyboard up) the large
  /// title and the filters are left out.
  static const double _roomyHeight = 420;

  late final TextEditingController _query = TextEditingController(
    text: widget.initialQuery?.trim() ?? '',
  );
  final FocusNode _focusNode = FocusNode();

  bool get _hasInitialQuery => _query.text.isNotEmpty;

  /// Puts a recent search back in the field and runs it.
  void _searchAgain(BuildContext context, String query) {
    _query.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    context.read<SearchProvider>().searchNow(query);
    context.read<SearchDiscoverProvider>().remember(query);
  }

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
          create: (context) {
            final search =
                SearchProvider(
                    context.read<ItemRepository>(),
                    context.read<LocationRepository>(),
                    context.read<TagRepository>(),
                    photos: context.read<ItemPhotoRepository>(),
                  )
                  ..loadTags()
                  ..selectStatus(widget.initialStatus);
            if (_hasInitialQuery) search.searchNow(_query.text);
            return search;
          },
        ),
        ChangeNotifierProvider(
          create: (context) => SearchDiscoverProvider(
            context.read<RecentSearchRepository>(),
            context.read<ItemRepository>(),
            context.read<LocationRepository>(),
            context.read<TagRepository>(),
          )..load(),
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
        onChanged: (context) {
          context.read<SearchProvider>().refresh();
          context.read<SearchDiscoverProvider>().load();
        },
        child: Builder(
          builder: (context) => Scaffold(
            body: LayoutBuilder(
              builder: (context, constraints) {
                final roomy = constraints.maxHeight >= _roomyHeight;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // On short screens with the keyboard up the tab bar already
                    // says where we are, and filters can wait until typing is
                    // done; the space goes to the results.
                    if (roomy) ...[
                      TabHeader(title: context.l10n.search),
                      const SizedBox(height: AppSpacing.md),
                    ] else
                      SizedBox(
                        height:
                            MediaQuery.paddingOf(context).top + AppSpacing.sm,
                      ),
                    // In the body so it grows with large text; a status shortcut
                    // from home keeps the keyboard down.
                    SearchField(
                      controller: _query,
                      focusNode: _focusNode,
                      // Keyboard down when there is something to show.
                      autofocus:
                          widget.initialStatus == null && !_hasInitialQuery,
                    ),
                    if (roomy) ...[
                      const SizedBox(height: AppSpacing.md - 2),
                      const SearchFilterBar(),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Expanded(
                      child: _SearchBody(
                        onSearchAgain: (query) => _searchAgain(context, query),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchBody extends StatelessWidget {
  const _SearchBody({required this.onSearchAgain});

  final ValueChanged<String> onSearchAgain;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = context.select((SearchProvider p) => p.status);
    final results = context.select((SearchProvider p) => p.results);
    final hasFilter = context.select((SearchProvider p) => p.hasActiveFilter);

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
              key: ValueKey(_switchKey(status, results, hasFilter)),
              child: status == SearchStatus.idle && !hasFilter
                  ? SearchDiscoverView(
                      onSearchAgain: onSearchAgain,
                      onOpenItem: (item) => _openItem(context, item.id),
                    )
                  : _body(context, status, results),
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
    bool hasFilter,
  ) {
    if (results.isNotEmpty) return 'results-${results.length}';
    return '${status.name}-empty-$hasFilter';
  }

  Widget _body(
    BuildContext context,
    SearchStatus status,
    List<ItemSearchResult> results,
  ) {
    final l10n = context.l10n;
    final hasFilter = context.select((SearchProvider p) => p.hasActiveFilter);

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

    return content;
  }
}

/// The item may be moved, renamed or deleted on its details screen, so the
/// search runs again when the user comes back.
Future<void> _openItem(BuildContext context, String itemId) async {
  final query = context.read<SearchProvider>().query;
  if (query.isNotEmpty) {
    unawaited(context.read<SearchDiscoverProvider>().remember(query));
  }
  await context.push(AppRoutes.itemPath(itemId));
  if (context.mounted) await context.read<SearchProvider>().refresh();
}
