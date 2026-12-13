import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/extensions/date_time_extensions.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/errors/localize_failure.dart';
import '../../../../core/utils/insets.dart';
import '../../../../core/services/data_changes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/confirm_delete_dialog.dart';
import '../../../../core/widgets/feedback_messages.dart';
import '../../../../core/widgets/glass_button.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../data/datasources/backup_service.dart';
import '../providers/backup_provider.dart';

/// Make a backup file, or restore one.
class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          BackupProvider(context.read<BackupService>())..load(),
      child: const _BackupView(),
    );
  }
}

class _BackupView extends StatelessWidget {
  const _BackupView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final work = context.select((BackupProvider p) => p.work);
    final last = context.select((BackupProvider p) => p.lastBackupAt);
    final locale = Localizations.localeOf(context);
    final busy = work != BackupWork.none;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.backupTitle)),
      body: ListView(
        padding: pageScrollPadding(context),
        children: [
          Text(
            l10n.backupIntro,
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          _BackupCard(
            icon: Icons.cloud_upload_outlined,
            title: l10n.createBackupTitle,
            body: l10n.createBackupBody,
            footer: last == null
                ? l10n.noBackupYet
                : l10n.lastBackupOn(last.toDateLabel(locale: locale)),
            action: GlassButton(
              onPressed: busy ? null : () => _createBackup(context),
              child: _ButtonLabel(
                busy: work == BackupWork.backingUp,
                label: l10n.createBackup,
                busyLabel: l10n.backingUp,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _BackupCard(
            icon: Icons.settings_backup_restore,
            title: l10n.restoreBackupTitle,
            body: l10n.restoreBackupBody,
            action: OutlinedButton(
              onPressed: busy ? null : () => _restoreBackup(context),
              child: _ButtonLabel(
                busy:
                    work == BackupWork.checking || work == BackupWork.restoring,
                label: l10n.chooseBackup,
                busyLabel: work == BackupWork.restoring
                    ? l10n.restoringBackup
                    : l10n.checkingBackup,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BackupCard extends StatelessWidget {
  const _BackupCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.action,
    this.footer,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? footer;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final footer = this.footer;
    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              GlassLeadingIcon(icon),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: textTheme.titleMedium),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            body,
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
          if (footer != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(footer, style: textTheme.labelLarge),
          ],
          const SizedBox(height: AppSpacing.md),
          action,
        ],
      ),
    );
  }
}

class _ButtonLabel extends StatelessWidget {
  const _ButtonLabel({
    required this.busy,
    required this.label,
    required this.busyLabel,
  });

  final bool busy;
  final String label;
  final String busyLabel;

  @override
  Widget build(BuildContext context) {
    if (!busy) return Text(label, textAlign: TextAlign.center);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox.square(
          dimension: AppSpacing.iconSm,
          child: CircularProgressIndicator.adaptive(strokeWidth: 2),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(child: Text(busyLabel, textAlign: TextAlign.center)),
      ],
    );
  }
}

Future<void> _createBackup(BuildContext context) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final error = await context.read<BackupProvider>().createBackup();
  messenger.showMessage(
    error == null ? l10n.backupCreated : localizeMessage(l10n, error),
  );
}

Future<void> _restoreBackup(BuildContext context) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final provider = context.read<BackupProvider>();
  final changes = context.read<DataChanges>();
  final router = GoRouter.of(context);
  final locale = Localizations.localeOf(context);

  final (:prepared, :error) = await provider.pickAndPrepare();
  if (error != null) {
    messenger.showMessage(localizeMessage(l10n, error));
    return;
  }
  if (prepared == null || !context.mounted) return;

  final manifest = prepared.manifest;
  final confirmed = await showConfirmDeleteDialog(
    context,
    title: l10n.restoreConfirmTitle(
      manifest.createdAt.toDateLabel(locale: locale),
    ),
    message: l10n.restoreConfirmMessage(
      l10n.itemCount(manifest.itemCount),
      l10n.photoCount(manifest.photoCount),
    ),
    confirmLabel: l10n.restoreConfirm,
  );
  if (!confirmed) {
    await provider.discard(prepared);
    return;
  }

  final restoreError = await provider.restore(prepared);
  if (restoreError != null) {
    messenger.showMessage(localizeMessage(l10n, restoreError));
    return;
  }
  messenger.showMessage(l10n.backupRestored);
  // Every screen reloads with the restored data, starting from home.
  changes.changed();
  router.go(AppRoutes.home);
}
