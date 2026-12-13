import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../extensions/app_l10n.dart';
import '../errors/localize_failure.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// The save error under a form, or nothing. Listens to [error] on its own,
/// so showing or clearing a message does not rebuild the form.
class FormErrorText extends StatelessWidget {
  const FormErrorText({required this.error, super.key});

  /// A repository message, localised with [localizeMessage].
  final ValueListenable<String?> error;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: error,
      builder: (context, error, _) {
        if (error == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: Text(
            localizeMessage(context.l10n, error),
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.of(context).error),
          ),
        );
      },
    );
  }
}
