import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/utils/app_accessibility.dart';
import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/status_message.dart';
import '../../../locations/data/repositories/location_repository.dart';
import '../providers/scan_provider.dart';
import '../scanner/code_scanner.dart';
import '../widgets/scan_frame.dart';
import '../widgets/scan_status_panel.dart';

/// Camera behind the frame. A camera preview is always shown on black.
const Color _cameraBackground = Color(0xFF000000);
const Color _onCamera = Color(0xFFFFFFFF);

/// Scans a Stashly QR label and opens its location.
class ScanScreen extends StatelessWidget {
  const ScanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => ScanProvider(context.read<LocationRepository>()),
      child: const _ScanView(),
    );
  }
}

class _ScanView extends StatefulWidget {
  const _ScanView();

  @override
  State<_ScanView> createState() => _ScanViewState();
}

class _ScanViewState extends State<_ScanView> {
  late final ScanProvider _scan = context.read<ScanProvider>();

  @override
  void initState() {
    super.initState();
    _scan.addListener(_openWhenFound);
  }

  @override
  void dispose() {
    _scan.removeListener(_openWhenFound);
    super.dispose();
  }

  void _openWhenFound() {
    final id = _scan.foundLocationId;
    if (_scan.status != ScanStatus.found || id == null || !mounted) return;
    unawaited(HapticFeedback.mediumImpact());
    // Leaves the scanner for the Locations tab, so Back from the location
    // goes up to the location list, not to the camera.
    context.go(AppRoutes.locationPath(id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = context.select((ScanProvider p) => p.status);
    final scanner = context.read<CodeScanner>();

    if (status == ScanStatus.permissionDenied ||
        status == ScanStatus.cameraUnavailable) {
      final denied = status == ScanStatus.permissionDenied;
      return Scaffold(
        appBar: AppBar(title: Text(l10n.scanLabel)),
        body: StatusMessage(
          icon: denied ? Icons.no_photography_outlined : Icons.videocam_off,
          title: denied
              ? l10n.cameraPermissionTitle
              : l10n.cameraUnavailableTitle,
          message: denied
              ? l10n.cameraPermissionBody
              : l10n.cameraUnavailableBody,
          actionLabel: denied ? l10n.openSettings : null,
          onAction: denied ? scanner.openSystemSettings : null,
          isError: true,
        ),
      );
    }

    final colors = AppColors.of(context);
    final rejected =
        status == ScanStatus.notStashlyCode ||
        status == ScanStatus.locationMissing ||
        status == ScanStatus.error;

    return Scaffold(
      backgroundColor: _cameraBackground,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(l10n.scanLabel),
        foregroundColor: _onCamera,
        titleTextStyle: Theme.of(context).textTheme.titleLarge
            ?.copyWith(color: _onCamera),
        systemOverlayStyle: SystemUiOverlayStyle.light,
        actions: [
          if (scanner.hasTorch)
            IconButton(
              tooltip: l10n.flashlight,
              icon: const Icon(Icons.flashlight_on_outlined),
              onPressed: scanner.toggleTorch,
            ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          scanner.buildView(
            onCode: _scan.handleCode,
            onFailure: _scan.reportFailure,
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => Column(
                children: [
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: motionAware(context, AppSpacing.fade),
                      child: ScanFrame(
                        key: ValueKey(rejected),
                        color: rejected ? colors.warning : colors.primary,
                        dimColor: colors.scrim,
                      ),
                    ),
                  ),
                  // Never taller than half the screen, so the frame stays
                  // visible with large text or in landscape.
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: constraints.maxHeight / 2,
                    ),
                    child: ScanStatusPanel(
                      status: status,
                      onScanAgain: _scan.resume,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
