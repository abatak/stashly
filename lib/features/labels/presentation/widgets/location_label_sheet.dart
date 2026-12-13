import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import '../../../../core/extensions/app_l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback_messages.dart';
import '../../../locations/data/models/location.dart';
import '../../../locations/data/models/location_path_format.dart';
import '../../data/models/location_label_code.dart';
import '../../data/datasources/label_printer.dart';
import 'location_label_card.dart';

/// Shows the printable QR label for the last location in [path].
Future<void> showLocationLabelSheet(
  BuildContext context, {
  required List<Location> path,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _LocationLabelSheet(path: path),
  );
}

class _LocationLabelSheet extends StatefulWidget {
  const _LocationLabelSheet({required this.path});

  final List<Location> path;

  @override
  State<_LocationLabelSheet> createState() => _LocationLabelSheetState();
}

class _LocationLabelSheetState extends State<_LocationLabelSheet> {
  final GlobalKey _labelKey = GlobalKey();

  /// True while a label is rendered and shared or printed; only the buttons
  /// listen.
  final ValueNotifier<bool> _busy = ValueNotifier(false);

  @override
  void dispose() {
    _busy.dispose();
    super.dispose();
  }

  /// Renders the on-screen label at print resolution.
  Future<LabelImage> _renderLabel(String title) async {
    final boundary =
        _labelKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 4);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return LabelImage(
        pngBytes: data!.buffer.asUint8List(),
        title: title,
        widthMillimeters: LocationLabelCard.printWidthMillimeters,
      );
    } finally {
      image.dispose();
    }
  }

  Future<void> _run(
    Future<void> Function(LabelPrinter printer, LabelImage label) action,
  ) async {
    if (_busy.value) return;
    final l10n = context.l10n;
    final printer = context.read<LabelPrinter>();
    final messenger = ScaffoldMessenger.of(context);
    _busy.value = true;
    try {
      final label = await _renderLabel(widget.path.last.name);
      await action(printer, label);
    } on Object {
      // Rendering and printing errors are technical; show a plain message.
      messenger.showMessage(l10n.labelFailed);
    } finally {
      if (mounted) _busy.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final location = widget.path.last;
    final parents = widget.path.length > 1
        ? formatLocationPath(widget.path.sublist(0, widget.path.length - 1))
        : null;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.md + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(l10n.qrLabel, style: textTheme.titleLarge),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.qrLabelHint,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.of(context).textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          // Scales down on narrow screens; printing uses the full size.
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: RepaintBoundary(
                key: _labelKey,
                child: LocationLabelCard(
                  code: LocationLabelCode.encode(location.id),
                  name: location.name,
                  path: parents,
                  caption: l10n.labelCaption,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ValueListenableBuilder<bool>(
            valueListenable: _busy,
            builder: (context, busy, _) => OverflowBar(
              alignment: MainAxisAlignment.end,
              spacing: AppSpacing.sm,
              overflowSpacing: AppSpacing.sm,
              overflowAlignment: OverflowBarAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () =>
                            _run((printer, label) => printer.shareLabel(label)),
                  icon: const Icon(Icons.ios_share_outlined),
                  label: Text(l10n.shareLabelPdf),
                ),
                FilledButton.icon(
                  onPressed: busy
                      ? null
                      : () =>
                            _run((printer, label) => printer.printLabel(label)),
                  icon: const Icon(Icons.print_outlined),
                  label: Text(l10n.printLabel),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
