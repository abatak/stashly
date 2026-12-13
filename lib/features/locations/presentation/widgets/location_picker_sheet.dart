import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/utils/app_accessibility.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/errors/localize_failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../voice/data/datasources/speech_service.dart';
import '../../../voice/presentation/widgets/voice_text_field.dart';
import '../../data/models/location.dart';
import '../../data/repositories/location_repository.dart';
import '../../data/models/location_path_format.dart';
import '../providers/location_list_provider.dart';
import '../../../../core/utils/load_status.dart';
import '../../../../core/widgets/accessible_progress.dart';

/// Lets the user browse the location hierarchy and choose a location,
/// starting at [initialLocationId] or at the root level.
///
/// Resolves to the path from the root down to the chosen location, or null
/// when the sheet is dismissed.
Future<List<Location>?> showLocationPicker(
  BuildContext context, {
  String? initialLocationId,
}) {
  return showModalBottomSheet<List<Location>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => Padding(
      // Keeps the confirm button above the keyboard while filtering.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.85,
        child: _LocationPicker(initialLocationId: initialLocationId),
      ),
    ),
  );
}

class _LocationPicker extends StatefulWidget {
  const _LocationPicker({required this.initialLocationId});

  final String? initialLocationId;

  @override
  State<_LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<_LocationPicker> {
  /// The level being browsed; null is the root.
  late final ValueNotifier<String?> _currentId = ValueNotifier(
    widget.initialLocationId,
  );

  void _show(String? locationId) => _currentId.value = locationId;

  @override
  void dispose() {
    _currentId.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: _currentId,
      builder: (context, currentId, _) => ChangeNotifierProvider(
        key: ValueKey(currentId),
        create: (context) => LocationListProvider(
          context.read<LocationRepository>(),
          locationId: currentId,
        )..load(),
        child: _PickerLevel(onShow: _show),
      ),
    );
  }
}

class _PickerLevel extends StatelessWidget {
  const _PickerLevel({required this.onShow});

  final ValueChanged<String?> onShow;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = context.select((LocationListProvider p) => p.status);
    final path = context.select((LocationListProvider p) => p.path);
    final textTheme = Theme.of(context).textTheme;
    final current = path.isEmpty ? null : path.last;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: ListTile(
                  leading: current == null
                      ? null
                      : Semantics(
                          button: true,
                          label: path.length > 1
                              ? l10n.goUpToNamed(path[path.length - 2].name)
                              : l10n.goUpToAllLocations,
                          excludeSemantics: true,
                          child: IconButton(
                            tooltip: l10n.upOneLevel,
                            icon: const Icon(Icons.arrow_back),
                            onPressed: () => onShow(current.parentId),
                          ),
                        ),
                  title: Semantics(
                    header: true,
                    label: current == null
                        ? l10n.chooseALocation
                        : spokenPath(path.map((location) => location.name)),
                    child: Text(
                      current?.name ?? l10n.chooseALocation,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium,
                    ),
                  ),
                  subtitle: path.length > 1
                      ? ExcludeSemantics(
                          child: Text(
                            formatLocationPath(path),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.of(context).textSecondary,
                            ),
                          ),
                        )
                      : null,
                ),
              ),
              const SliverToBoxAdapter(child: Divider(height: 1)),
              switch (status) {
                LoadStatus.loading => SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: AccessibleProgress(label: l10n.loading),
                  ),
                ),
                LoadStatus.error => SliverToBoxAdapter(
                  child: StatusMessage(
                    icon: Icons.error_outline,
                    title: l10n.couldNotLoadLocations,
                    message: localizeMessage(
                      l10n,
                      context.read<LocationListProvider>().errorMessage,
                    ),
                    actionLabel: l10n.showAllLocations,
                    onAction: () => onShow(null),
                    isError: true,
                  ),
                ),
                LoadStatus.ready => _PickerChildren(
                  key: ValueKey(
                    context.read<LocationListProvider>().locationId,
                  ),
                  onOpen: onShow,
                ),
              },
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.md + MediaQuery.paddingOf(context).bottom,
          ),
          child: FilledButton(
            onPressed: current == null || status != LoadStatus.ready
                ? null
                : () {
                    unawaited(HapticFeedback.selectionClick());
                    announceAction(context, l10n.namedSelected(current.name));
                    Navigator.of(context).pop(path);
                  },
            child: Text(
              current == null
                  ? l10n.openLocationToChoose
                  : l10n.storeInNamed(current.name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }
}

class _PickerChildren extends StatefulWidget {
  const _PickerChildren({required this.onOpen, super.key});

  final ValueChanged<String> onOpen;

  @override
  State<_PickerChildren> createState() => _PickerChildrenState();
}

class _PickerChildrenState extends State<_PickerChildren> {
  final TextEditingController _filter = TextEditingController();

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final children = context.select((LocationListProvider p) => p.children);

    if (children.isEmpty) {
      final current = context.read<LocationListProvider>().currentLocation;
      return SliverToBoxAdapter(
        child: StatusMessage(
          icon: Icons.place_outlined,
          title: current == null
              ? l10n.noLocationsYet
              : l10n.noLocationsInsideNamed(current.name),
          message: current == null
              ? l10n.createLocationFirst
              : l10n.youCanStoreHere,
        ),
      );
    }

    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: VoiceTextField(
              controller: _filter,
              listenKind: SpeechListenKind.search,
              labelText: l10n.searchThisLevel,
              hintText: l10n.searchThisLevelHint,
              floatingLabelBehavior: FloatingLabelBehavior.never,
              prefixIcon: const Icon(Icons.search),
              textInputAction: TextInputAction.search,
            ),
          ),
        ),
        // Only the list follows the typed (or spoken) filter; the field
        // itself is not rebuilt.
        ValueListenableBuilder(
          valueListenable: _filter,
          builder: (context, filter, _) {
            final query = filter.text.trim().toLowerCase();
            final matches = query.isEmpty
                ? children
                : [
                    for (final location in children)
                      if (location.name.toLowerCase().contains(query)) location,
                  ];
            if (matches.isEmpty) {
              return SliverToBoxAdapter(
                child: StatusMessage(
                  icon: Icons.search_off,
                  title: l10n.noMatchingLocations,
                  message: l10n.noMatchingLocationsMessage,
                ),
              );
            }
            return SliverList.builder(
              itemCount: matches.length,
              itemBuilder: (context, index) {
                final location = matches[index];
                return Semantics(
                  button: true,
                  label: l10n.openNamed(location.name),
                  excludeSemantics: true,
                  child: ListTile(
                    key: ValueKey(location.id),
                    leading: const ExcludeSemantics(
                      child: Icon(Icons.place_outlined),
                    ),
                    title: Text(
                      location.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const ExcludeSemantics(
                      child: Icon(Icons.chevron_right),
                    ),
                    onTap: () => widget.onOpen(location.id),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
