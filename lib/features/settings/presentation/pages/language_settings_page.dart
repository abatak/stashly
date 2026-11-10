import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/layout/insets.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../domain/locale_preference.dart';
import '../providers/locale_settings_provider.dart';

/// Lists the seven app languages in their native names.
class LanguageSettingsPage extends StatelessWidget {
  const LanguageSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final selected = context.select(
      (LocaleSettingsProvider p) =>
          p.activeLanguage(View.of(context).platformDispatcher.locales),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.language)),
      body: ListView(
        padding: pageScrollPadding(context),
        children: [
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Column(
              children: [
                for (final option in LocalePreference.languages)
                  Semantics(
                    selected: option == selected,
                    button: true,
                    child: ListTile(
                      title: Text(
                        option.nativeName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: option == selected
                          ? ExcludeSemantics(
                              child: Icon(
                                Icons.check,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            )
                          : null,
                      selected: option == selected,
                      onTap: () {
                        context.read<LocaleSettingsProvider>().setPreference(
                          option,
                        );
                        if (context.mounted) context.pop();
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
