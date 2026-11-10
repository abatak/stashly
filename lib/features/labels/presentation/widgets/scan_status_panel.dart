import 'package:flutter/material.dart';

import '../../../../core/accessibility/app_accessibility.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/glass_card.dart';
import '../providers/scan_provider.dart';

/// What the scanner is doing, shown under the camera frame and announced
/// to screen readers when it changes.
class ScanStatusPanel extends StatelessWidget {
  const ScanStatusPanel({
    required this.status,
    required this.onScanAgain,
    super.key,
  });

  final ScanStatus status;
  final VoidCallback onScanAgain;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    final (
      IconData icon,
      Color tint,
      String title,
      String? message,
    ) = switch (status) {
      ScanStatus.notStashlyCode => (
        Icons.qr_code_2,
        colors.warning,
        l10n.scanNotStashlyTitle,
        l10n.scanNotStashlyMessage,
      ),
      ScanStatus.locationMissing => (
        Icons.location_off_outlined,
        colors.warning,
        l10n.scanLocationMissingTitle,
        l10n.scanLocationMissingMessage,
      ),
      ScanStatus.error => (
        Icons.error_outline,
        colors.error,
        l10n.scanErrorTitle,
        null,
      ),
      ScanStatus.checking || ScanStatus.found => (
        Icons.hourglass_top,
        colors.primary,
        l10n.scanChecking,
        null,
      ),
      _ => (Icons.qr_code_scanner, colors.primary, l10n.scanHint, null),
    };

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: GlassCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: SingleChildScrollView(
          child: AnimatedSwitcher(
            duration: motionAware(context, AppSpacing.fade),
            child: Semantics(
              key: ValueKey(status),
              liveRegion: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      ExcludeSemantics(child: Icon(icon, color: tint)),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(title, style: textTheme.titleMedium),
                      ),
                    ],
                  ),
                  if (message != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      message,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                  if (status == ScanStatus.error) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton(
                        onPressed: onScanAgain,
                        child: Text(l10n.scanAgain),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
