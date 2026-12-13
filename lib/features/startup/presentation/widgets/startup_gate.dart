import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/errors/localize_failure.dart';
import '../../../../core/widgets/status_message.dart';
import '../providers/app_startup_provider.dart';
import '../../../../core/widgets/accessible_progress.dart';

/// Shows [child] once local storage is ready; until then a loading screen,
/// or an error with a retry when storage could not be opened.
class StartupGate extends StatelessWidget {
  const StartupGate({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final status = context.select((AppStartupProvider p) => p.status);
    if (status == AppStartupStatus.ready) return child;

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
