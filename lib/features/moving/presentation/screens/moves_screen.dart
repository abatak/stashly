import 'package:flutter/material.dart';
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
import '../../../../core/widgets/feedback_messages.dart';
import '../../../../core/widgets/icon_tile.dart';
import '../../../../core/widgets/page_sections.dart';
import '../../../../core/widgets/status_message.dart';
import '../../data/repositories/move_repository.dart';
import '../providers/moves_provider.dart';
import '../widgets/move_sheets.dart';
import '../widgets/move_widgets.dart';
import '../../../../core/utils/load_status.dart';
import '../../../../core/widgets/accessible_progress.dart';

/// Moving mode: what it is for, and the moves so far.
class MovesScreen extends StatelessWidget {
  const MovesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          MovesProvider(context.read<MoveRepository>())..load(),
      child: ReloadOnDataChanges(
        onChanged: (context) => context.read<MovesProvider>().load(),
        child: const _MovesView(),
      ),
    );
  }
}

class _MovesView extends StatelessWidget {
  const _MovesView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = context.select((MovesProvider p) => p.status);
    final moves = context.select((MovesProvider p) => p.moves);
    final provider = context.read<MovesProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.movingMode)),
      body: AnimatedSwitcher(
        duration: motionAware(context, AppSpacing.fade),
        child: KeyedSubtree(
          key: ValueKey(status),
          child: switch (status) {
            LoadStatus.loading => AccessibleProgress(label: l10n.loading),
            LoadStatus.error => StatusMessage(
              icon: Icons.error_outline,
              title: l10n.couldNotLoadMoves,
              message: localizeMessage(l10n, provider.errorMessage),
              actionLabel: l10n.tryAgain,
              onAction: provider.load,
              isError: true,
            ),
            LoadStatus.ready => ListView(
              padding: pageScrollPadding(context, top: AppSpacing.sm),
              children: [
                _MovingIntro(onStart: () => _startMove(context)),
                if (moves.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  SectionHeader(l10n.yourMoves),
                  const SizedBox(height: AppSpacing.sm + 4),
                  for (final move in moves)
                    MoveCard(
                      key: ValueKey(move.id),
                      move: move,
                      onTap: () => context.push(AppRoutes.movePath(move.id)),
                    ),
                ],
              ],
            ),
          },
        ),
      ),
    );
  }
}

class _MovingIntro extends StatelessWidget {
  const _MovingIntro({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg + 4),
        border: Border.all(color: colors.line),
        boxShadow: colors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: IconTile(
              Icons.local_shipping_outlined,
              size: AppSpacing.iconLg,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Semantics(
            header: true,
            child: Text(l10n.movingIntroTitle, style: textTheme.titleLarge),
          ),
          const SizedBox(height: AppSpacing.xs + AppSpacing.xxs),
          Text(
            l10n.movingIntroMessage,
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: onStart,
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.startMove),
          ),
        ],
      ),
    );
  }
}

Future<void> _startMove(BuildContext context) async {
  final l10n = context.l10n;
  final provider = context.read<MovesProvider>();
  final changes = context.read<DataChanges>();
  final messenger = ScaffoldMessenger.of(context);
  final draft = await showStartMoveSheet(context);
  if (draft == null || !context.mounted) return;
  try {
    final id = await provider.create(
      name: draft.name,
      boxCount: draft.boxCount,
      boxName: l10n.moveBoxName,
    );
    // The move and its boxes are places, so Places and Home change too.
    changes.changed();
    if (context.mounted) await context.push(AppRoutes.movePath(id));
  } on Object catch (error) {
    messenger.showMessage(localizeFailure(l10n, error));
  }
}
