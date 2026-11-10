import 'package:flutter/material.dart';

import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_card.dart';

/// Opens the QR scanner; sits beside the search bar at the same height.
class ScanLabelButton extends StatelessWidget {
  const ScanLabelButton({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Tooltip(
      message: l10n.scanLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSpacing.searchBarHeight,
          minHeight: AppSpacing.searchBarHeight,
        ),
        child: GlassCard(
          elevated: false,
          onTap: onTap,
          semanticLabel: l10n.scanLabel,
          excludeChildSemantics: true,
          child: Center(
            child: Icon(
              Icons.qr_code_scanner,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      ),
    );
  }
}
