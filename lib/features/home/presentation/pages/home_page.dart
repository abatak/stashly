import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/accessibility/app_accessibility.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/l10n/localize_failure.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../locations/presentation/pages/location_list_page.dart';
import '../../../startup/presentation/providers/app_startup_provider.dart';

/// Entry screen: waits for local storage, then shows the root locations.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.select((AppStartupProvider p) => p.status);
    if (status == AppStartupStatus.ready) return const LocationListPage();

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.appTitle)),
      body: status == AppStartupStatus.error
          ? const _StartupError()
          : AccessibleProgress(label: context.l10n.loading),
    );
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError();

  @override
  Widget build(BuildContext context) {
    final startup = context.read<AppStartupProvider>();
    return StatusMessage(
      icon: Icons.error_outline,
      title: localizeMessage(
        context.l10n,
        startup.errorMessage ?? context.l10n.couldNotStartUp,
      ),
      actionLabel: context.l10n.tryAgain,
      onAction: startup.initialize,
      isError: true,
    );
  }
}
