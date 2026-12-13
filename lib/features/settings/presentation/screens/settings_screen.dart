import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/utils/insets.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_card.dart';
import '../providers/locale_settings_provider.dart';
import '../widgets/appearance_picker.dart';

/// Appearance, language, trash, backup and the intro tour again.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = context.select((LocaleSettingsProvider p) => p.preference);
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        padding: pageScrollPadding(context),
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.appearance,
              style: textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const AppearancePicker(),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            header: true,
            child: Text(
              l10n.language,
              style: textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassCard(
            child: ListTile(
              title: Text(
                l10n.language,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                language.nativeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.language),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            header: true,
            child: Text(
              l10n.dataSection,
              style: textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassCard(
            child: ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(l10n.trash),
              subtitle: Text(l10n.trashSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.trash),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassCard(
            child: ListTile(
              leading: const Icon(Icons.cloud_upload_outlined),
              title: Text(l10n.backupTitle),
              subtitle: Text(l10n.backupSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.backup),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            header: true,
            child: Text(
              l10n.helpSection,
              style: textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          GlassCard(
            child: ListTile(
              leading: const Icon(Icons.auto_stories_outlined),
              title: Text(l10n.replayTour),
              subtitle: Text(l10n.replayTourSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(AppRoutes.tour),
            ),
          ),
        ],
      ),
    );
  }
}
