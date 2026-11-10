import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/accessibility/app_accessibility.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/l10n/localize_failure.dart';
import '../../../../core/state/reload_on_data_changes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback_messages.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../home/presentation/providers/home_overview_provider.dart';
import '../../../items/domain/entities/item.dart';
import '../../../items/domain/repositories/item_photo_repository.dart';
import '../../../items/domain/repositories/item_repository.dart';
import '../../../items/domain/repositories/item_status_repository.dart';
import '../../../items/presentation/providers/item_list_provider.dart';
import '../../../labels/presentation/widgets/location_label_sheet.dart';
import '../../../reminders/domain/repositories/reminder_repository.dart';
import '../../../tags/domain/repositories/tag_repository.dart';
import '../../domain/entities/location.dart';
import '../../domain/repositories/location_repository.dart';
import '../providers/location_list_provider.dart';
import '../widgets/home_root_body.dart';
import '../widgets/location_contents_view.dart';
import '../widgets/location_delete_dialogs.dart';
import '../widgets/location_name_dialog.dart';

/// Shows what is inside [locationId], or the root locations when null.
/// Items can only be stored in a location, so the root level has none.
class LocationListPage extends StatelessWidget {
  const LocationListPage({this.locationId, super.key});

  final String? locationId;

  @override
  Widget build(BuildContext context) {
    final id = locationId;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) => LocationListProvider(
            context.read<LocationRepository>(),
            locationId: id,
          )..load(),
        ),
        if (id != null)
          ChangeNotifierProvider(
            create: (context) => ItemListProvider(
              context.read<ItemRepository>(),
              context.read<TagRepository>(),
              locationId: id,
              photos: context.read<ItemPhotoRepository>(),
            )..load(),
          ),
        if (id == null)
          ChangeNotifierProvider(
            create: (context) => HomeOverviewProvider(
              context.read<ItemRepository>(),
              context.read<LocationRepository>(),
              context.read<ReminderRepository>(),
              context.read<TagRepository>(),
              status: context.read<ItemStatusRepository>(),
              photos: context.read<ItemPhotoRepository>(),
            )..load(),
          ),
      ],
      child: ReloadOnDataChanges(
        onChanged: _refreshAfterReturn,
        child: _LocationListView(isRoot: id == null),
      ),
    );
  }
}

class _LocationListView extends StatelessWidget {
  const _LocationListView({required this.isRoot});

  final bool isRoot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = context.select((LocationListProvider p) => p.status);
    final isReady = status == LocationListStatus.ready;

    return Scaffold(
      appBar: AppBar(
        title: const _LocationTitle(),
        actions: [
          IconButton(
            tooltip: l10n.searchItems,
            icon: const Icon(Icons.search),
            onPressed: () => _openSearch(context),
          ),
          if (!isRoot && isReady)
            IconButton(
              tooltip: l10n.qrLabel,
              icon: const Icon(Icons.qr_code_2),
              onPressed: () => _showLabel(context),
            ),
          if (isRoot) ...[
            IconButton(
              tooltip: l10n.addItem,
              icon: const Icon(Icons.add_box_outlined),
              onPressed: () => _quickAdd(context),
            ),
            IconButton(
              tooltip: l10n.openSettings,
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => context.push(AppRoutes.settings),
            ),
          ],
        ],
      ),
      body: AnimatedSwitcher(
        duration: motionAware(context, AppSpacing.fade),
        child: KeyedSubtree(
          key: ValueKey(status),
          child: switch (status) {
            LocationListStatus.loading => AccessibleProgress(
              label: l10n.loading,
            ),
            LocationListStatus.error => const _LoadError(),
            LocationListStatus.ready when isRoot => HomeRootBody(
              onSearch: () => _openSearch(context),
              onScan: () => _openScanner(context),
              onShowLent: () => _openLentItems(context),
              onQuickAdd: () => _quickAdd(context),
              onOpenLocation: (location) => _openLocation(context, location),
              onRenameLocation: (location) =>
                  _renameLocation(context, location),
              onDeleteLocation: (location) =>
                  _deleteLocation(context, location),
              onOpenItem: (item) => _openItem(context, item),
            ),
            LocationListStatus.ready => LocationContentsView(
              onAddLocation: () => _addLocation(context),
              onOpenLocation: (location) => _openLocation(context, location),
              onRenameLocation: (location) =>
                  _renameLocation(context, location),
              onDeleteLocation: (location) =>
                  _deleteLocation(context, location),
              onOpenItem: (item) => _openItem(context, item),
            ),
          },
        ),
      ),
      floatingActionButton: !isReady
          ? null
          : isRoot
          ? FloatingActionButton.extended(
              onPressed: () => _addLocation(context),
              icon: const Icon(Icons.add),
              label: Text(l10n.addLocation),
            )
          : FloatingActionButton.extended(
              onPressed: () => _addItem(context),
              icon: const Icon(Icons.add),
              label: Text(l10n.addItem),
            ),
    );
  }
}

class _LocationTitle extends StatelessWidget {
  const _LocationTitle();

  @override
  Widget build(BuildContext context) {
    final path = context.select((LocationListProvider p) => p.path);
    if (path.isEmpty) return Text(context.l10n.appTitle);

    final trail = spokenPath(path.map((location) => location.name));
    return Semantics(
      header: true,
      label: trail,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(path.last.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          if (path.length > 1)
            Text(
              path.map((location) => location.name).join(' / '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.of(context).textSecondary),
            ),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.read<LocationListProvider>();
    return StatusMessage(
      icon: Icons.error_outline,
      title: l10n.couldNotLoadLocations,
      message: localizeMessage(l10n, provider.errorMessage),
      actionLabel: l10n.tryAgain,
      onAction: provider.load,
      isError: true,
    );
  }
}

/// Items may have been added, moved or deleted on the screens opened from
/// here, so lists on this screen are refreshed when the user comes back.
void _refreshAfterReturn(BuildContext context) {
  context.read<LocationListProvider>().load();
  final locationId = context.read<LocationListProvider>().locationId;
  if (locationId == null) {
    context.read<HomeOverviewProvider>().load();
  } else {
    context.read<ItemListProvider>().load();
  }
}

Future<void> _openLocation(BuildContext context, Location location) async {
  await context.push(AppRoutes.locationPath(location.id));
  if (context.mounted) _refreshAfterReturn(context);
}

Future<void> _openSearch(BuildContext context) async {
  await context.push(AppRoutes.search);
  if (context.mounted) _refreshAfterReturn(context);
}

Future<void> _openLentItems(BuildContext context) async {
  await context.push(
    AppRoutes.searchPath(status: ItemStatus.lent.storageValue),
  );
  if (context.mounted) _refreshAfterReturn(context);
}

Future<void> _openScanner(BuildContext context) async {
  await context.push(AppRoutes.scan);
  if (context.mounted) _refreshAfterReturn(context);
}

Future<void> _showLabel(BuildContext context) {
  final path = context.read<LocationListProvider>().path;
  if (path.isEmpty) return Future.value();
  return showLocationLabelSheet(context, path: path);
}

Future<void> _openItem(BuildContext context, Item item) async {
  await context.push(AppRoutes.itemPath(item.id));
  if (context.mounted) _refreshAfterReturn(context);
}

Future<void> _quickAdd(BuildContext context) async {
  await context.push(AppRoutes.quickAdd);
  if (context.mounted) _refreshAfterReturn(context);
}

Future<void> _addItem(BuildContext context) async {
  final locationId = context.read<LocationListProvider>().locationId;
  if (locationId == null) return;
  await context.push(AppRoutes.newItemPath(locationId: locationId));
  if (context.mounted) _refreshAfterReturn(context);
}

Future<void> _addLocation(BuildContext context) async {
  final l10n = context.l10n;
  final provider = context.read<LocationListProvider>();
  final parent = provider.currentLocation;
  await showLocationNameDialog(
    context,
    title: parent == null ? l10n.newLocation : l10n.newLocationIn(parent.name),
    confirmLabel: l10n.add,
    onSubmit: provider.createLocation,
  );
  if (context.mounted) _refreshAfterReturn(context);
}

Future<void> _renameLocation(BuildContext context, Location location) {
  final provider = context.read<LocationListProvider>();
  return showLocationNameDialog(
    context,
    title: context.l10n.renameLocation,
    confirmLabel: context.l10n.save,
    initialName: location.name,
    onSubmit: (name) => provider.renameLocation(location, name),
  );
}

Future<void> _deleteLocation(BuildContext context, Location location) async {
  final provider = context.read<LocationListProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;

  final check = await provider.checkDeletion(location);
  if (!context.mounted) return;

  switch (check) {
    case DeletionCheckFailed(:final message):
      messenger.showMessage(localizeMessage(l10n, message));
    case DeletionBlocked(:final contents):
      await showLocationNotEmptyDialog(context, location, contents);
    case DeletionAllowed(:final trashedItemCount):
      final confirmed = await showDeleteLocationDialog(
        context,
        location,
        trashedItemCount: trashedItemCount,
      );
      if (!confirmed) return;
      final error = await provider.deleteLocation(location);
      messenger.showMessage(
        error != null
            ? localizeMessage(l10n, error)
            : l10n.deletedNamed(location.name),
      );
      if (error == null && context.mounted) _refreshAfterReturn(context);
  }
}
