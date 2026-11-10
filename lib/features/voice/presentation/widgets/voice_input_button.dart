import 'package:flutter/material.dart';

import '../../../../core/accessibility/app_accessibility.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/l10n/localize_failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback_messages.dart';
import '../providers/voice_input_controller.dart';
import '../../../../core/widgets/adaptive_dialog_action.dart';

/// Microphone control with idle / listening / error / unavailable states.
class VoiceInputButton extends StatelessWidget {
  const VoiceInputButton({
    required this.controller,
    this.enabled = true,
    super.key,
  });

  final VoiceInputController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final status = controller.status;
        final colors = AppColors.of(context);
        final listening = status == VoiceInputStatus.listening;
        final muted =
            status == VoiceInputStatus.unavailable ||
            status == VoiceInputStatus.permissionDenied;
        final tooltip = switch (status) {
          VoiceInputStatus.listening => l10n.stopVoiceInput,
          VoiceInputStatus.processing => l10n.processingVoiceInput,
          VoiceInputStatus.unavailable => l10n.voiceInputUnavailable,
          VoiceInputStatus.permissionDenied => l10n.microphonePermissionNeeded,
          VoiceInputStatus.error => l10n.voiceInputFailed,
          VoiceInputStatus.idle => l10n.startVoiceInput,
        };

        return IconButton(
          tooltip: tooltip,
          onPressed: !enabled ? null : () => _onPressed(context, controller),
          color: listening
              ? colors.primary
              : muted
              ? colors.textSecondary
              : null,
          icon: _VoiceMicIcon(status: status, color: colors.primary),
        );
      },
    );
  }
}

class _VoiceMicIcon extends StatelessWidget {
  const _VoiceMicIcon({required this.status, required this.color});

  final VoiceInputStatus status;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final listening = status == VoiceInputStatus.listening;
    final icon = switch (status) {
      VoiceInputStatus.listening || VoiceInputStatus.processing => Icons.mic,
      VoiceInputStatus.unavailable ||
      VoiceInputStatus.permissionDenied => Icons.mic_off_outlined,
      VoiceInputStatus.error ||
      VoiceInputStatus.idle => Icons.mic_none_outlined,
    };

    return AnimatedContainer(
      duration: motionAware(context, AppSpacing.fade),
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: listening ? color.withValues(alpha: 0.12) : Colors.transparent,
      ),
      child: Icon(icon),
    );
  }
}

Future<void> _onPressed(
  BuildContext context,
  VoiceInputController controller,
) async {
  await controller.toggle();
  if (!context.mounted) return;
  if (controller.status == VoiceInputStatus.permissionDenied) {
    await showMicrophonePermissionDialog(
      context,
      openSettings: controller.needsSettings ? controller.openSettings : null,
    );
  } else if (controller.status == VoiceInputStatus.error ||
      controller.status == VoiceInputStatus.unavailable) {
    final message = controller.errorMessage;
    if (message != null) {
      ScaffoldMessenger.of(context)
          .showMessage(localizeMessage(context.l10n, message));
    }
  }
}

Future<void> showMicrophonePermissionDialog(
  BuildContext context, {
  Future<void> Function()? openSettings,
}) {
  final l10n = context.l10n;
  return showAdaptiveDialog<void>(
    context: context,
    builder: (context) {
      return AlertDialog.adaptive(
        title: Text(l10n.microphonePermissionTitle),
        content: Text(l10n.microphonePermissionBody),
        actions: [
          AdaptiveDialogAction(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.notNow),
          ),
          if (openSettings != null)
            AdaptiveDialogAction(
              isDefault: true,
              onPressed: () async {
                Navigator.of(context).pop();
                await openSettings();
              },
              child: Text(l10n.openSettings),
            ),
        ],
      );
    },
  );
}

/// Compact live transcript shown while this field's microphone is active.
class VoiceListeningBanner extends StatelessWidget {
  const VoiceListeningBanner({required this.controller, super.key});

  final VoiceInputController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.isListening &&
            controller.status != VoiceInputStatus.processing) {
          return const SizedBox.shrink();
        }
        final colors = AppColors.of(context);
        final live = controller.liveText;
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  container: true,
                  label: live.isEmpty
                      ? l10n.listening
                      : l10n.listeningWithText(live),
                  excludeSemantics: true,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.mic, color: colors.primary, size: 20),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.listeningEllipsis,
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(color: colors.primary),
                            ),
                            if (live.isNotEmpty)
                              Text(
                                live,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.stopVoiceInput,
                onPressed: controller.stop,
                icon: const Icon(Icons.stop_circle_outlined),
              ),
            ],
          ),
        );
      },
    );
  }
}
