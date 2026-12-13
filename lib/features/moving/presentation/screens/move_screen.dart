import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/utils/app_accessibility.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/errors/localize_failure.dart';
import '../../../../core/utils/insets.dart';
import '../../../../core/services/data_changes.dart';
import '../../../../core/widgets/reload_on_data_changes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/confirm_delete_dialog.dart';
import '../../../../core/widgets/feedback_messages.dart';
import '../../../../core/widgets/status_message.dart';
import '../../data/models/move.dart';
import '../../data/repositories/move_repository.dart';
import '../widgets/move_labels.dart';
import '../providers/move_provider.dart';
import '../widgets/move_sheets.dart';
import '../widgets/move_widgets.dart';
import '../../../../core/widgets/accessible_progress.dart';

/// One move: progress, every box with a tick for unpacked, and printing
/// all labels at once.
class MoveScreen extends StatelessWidget {
  const MoveScreen({required this.moveId, super.key});

  final String moveId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          MoveProvider(context.read<MoveRepository>(), moveId: moveId)..load(),
      child: ReloadOnDataChanges(
        onChanged: (context) => context.read<MoveProvider>().load(),
        child: const _MoveView(),
      ),
    );
  }
}

class _MoveView extends StatefulWidget {
  const _MoveView();

  @override
  State<_MoveView> createState() => _MoveViewState();
}

class _MoveViewState extends State<_MoveView> {
  /// True while labels are being rendered and handed to the printer.
  final ValueNotifier<bool> _printing = ValueNotifier(false);

  @override
  void dispose() {
    _printing.dispose();
    super.dispose();
  }

  Future<void> _labels({required bool share}) async {
    final provider = context.read<MoveProvider>();
    final move = provider.move;
    if (move == null || provider.boxes.isEmpty || _printing.value) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    _printing.value = true;
    try {
      await printMoveLabels(
        context,
        move: move,
        boxes: provider.boxes,
        share: share,
      );
    } on Object {
      messenger.showMessage(l10n.labelFailed);
    } finally {
      if (mounted) _printing.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = context.select((MoveProvider p) => p.status);
    final move = context.select((MoveProvider p) => p.move);
    final boxes = context.select((MoveProvider p) => p.boxes);
    final provider = context.read<MoveProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          move?.name ?? l10n.movingMode,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (status == MoveStatus.ready)
            PopupMenuButton<_MoveAction>(
              onSelected: (action) => switch (action) {
                _MoveAction.share => _labels(share: true),
                _MoveAction.tidy => _removeEmpty(context),
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: _MoveAction.share,
                  enabled: boxes.isNotEmpty,
                  child: Text(l10n.shareAllLabels),
                ),
                PopupMenuItem(
                  value: _MoveAction.tidy,
                  enabled: provider.hasEmptyUnpacked,
                  child: Text(l10n.removeEmptyBoxes),
                ),
              ],
            ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: motionAware(context, AppSpacing.fade),
        child: KeyedSubtree(
          key: ValueKey(status),
          child: switch (status) {
            MoveStatus.loading => AccessibleProgress(label: l10n.loading),
            MoveStatus.gone => StatusMessage(
              icon: Icons.inventory_2_outlined,
              title: l10n.locationNoLongerExists,
            ),
            MoveStatus.error => StatusMessage(
              icon: Icons.error_outline,
              title: l10n.couldNotLoadMoves,
              message: localizeMessage(l10n, provider.errorMessage),
              actionLabel: l10n.tryAgain,
              onAction: provider.load,
              isError: true,
            ),
            MoveStatus.ready => ListView.builder(
              padding: pageScrollPadding(context, top: AppSpacing.sm),
              itemCount: boxes.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _MoveHeader(
                    move: move!,
                    printing: _printing,
                    onPrint: () => _labels(share: false),
                    onAddBoxes: () => _addBoxes(context),
                  );
                }
                final box = boxes[index - 1];
                return MoveBoxTile(
                  key: ValueKey(box.id),
                  box: box,
                  onOpen: () => context.push(AppRoutes.locationPath(box.id)),
                  onUnpackedChanged: (unpacked) =>
                      _setUnpacked(context, box, unpacked),
                );
              },
            ),
          },
        ),
      ),
    );
  }
}

enum _MoveAction { share, tidy }

class _MoveHeader extends StatelessWidget {
  const _MoveHeader({
    required this.move,
    required this.printing,
    required this.onPrint,
    required this.onAddBoxes,
  });

  final Move move;
  final ValueListenable<bool> printing;
  final VoidCallback onPrint;
  final VoidCallback onAddBoxes;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MoveProgress(move: move),
          if (move.isDone) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.moveDone,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(color: colors.success),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          ValueListenableBuilder<bool>(
            valueListenable: printing,
            builder: (context, busy, _) => OverflowBar(
              alignment: MainAxisAlignment.start,
              spacing: AppSpacing.sm,
              overflowSpacing: AppSpacing.sm,
              children: [
                FilledButton.icon(
                  onPressed: busy ? null : onPrint,
                  icon: busy
                      ? const SizedBox.square(
                          dimension: AppSpacing.iconSm,
                          child: CircularProgressIndicator.adaptive(
                            strokeWidth: AppSpacing.spinnerStroke,
                          ),
                        )
                      : const Icon(Icons.print_outlined),
                  label: Text(
                    busy ? l10n.preparingLabels : l10n.printAllLabels,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: onAddBoxes,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.addBoxes),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _setUnpacked(
  BuildContext context,
  MoveBox box,
  bool unpacked,
) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final changes = context.read<DataChanges>();
  _unpackFeedback(unpacked);
  final error = await context.read<MoveProvider>().setUnpacked(
    box,
    unpacked: unpacked,
  );
  if (error != null) {
    messenger.showMessage(localizeMessage(l10n, error));
  } else {
    changes.changed();
  }
}

void _unpackFeedback(bool unpacked) {
  if (unpacked) HapticFeedback.lightImpact();
}

Future<void> _addBoxes(BuildContext context) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final provider = context.read<MoveProvider>();
  final changes = context.read<DataChanges>();
  final count = await showAddBoxesSheet(context);
  if (count == null) return;
  final error = await provider.addBoxes(count, boxName: l10n.moveBoxName);
  if (error != null) {
    messenger.showMessage(localizeMessage(l10n, error));
  } else {
    changes.changed();
  }
}

Future<void> _removeEmpty(BuildContext context) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final provider = context.read<MoveProvider>();
  final changes = context.read<DataChanges>();
  final router = GoRouter.of(context);
  final confirmed = await showConfirmDeleteDialog(
    context,
    title: l10n.removeEmptyBoxes,
    message: l10n.removeEmptyBoxesMessage,
    confirmLabel: l10n.removeEmptyBoxes,
  );
  if (!confirmed) return;
  final (:removed, :error) = await provider.removeEmptyUnpacked();
  if (error != null) {
    messenger.showMessage(localizeMessage(l10n, error));
    return;
  }
  messenger.showMessage(l10n.boxesRemoved(removed));
  changes.changed();
  // The move itself is gone once its last box is.
  if (provider.status == MoveStatus.gone && router.canPop()) router.pop();
}
