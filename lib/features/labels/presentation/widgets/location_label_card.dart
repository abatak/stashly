import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/theme/app_spacing.dart';

/// Paper colours for printed labels. A label is printed, so it is always
/// dark ink on white regardless of the app theme.
abstract final class LabelPaper {
  static const Color paper = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF111418);
  static const Color mutedInk = Color(0xFF55606C);
  static const Color edge = Color(0xFFD5DCE3);
}

/// The printable label: QR code, location name, its path and a caption.
///
/// Text is not scaled with the system text size because the label is a
/// fixed-size print, not part of the app's reading UI.
class LocationLabelCard extends StatelessWidget {
  const LocationLabelCard({
    required this.code,
    required this.name,
    required this.path,
    required this.caption,
    super.key,
  });

  final String code;
  final String name;
  final String? path;
  final String caption;

  /// Logical width; printing maps this to [printWidthMillimeters].
  static const double width = 300;
  static const double printWidthMillimeters = 62;
  static const double _qrSize = 112;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final path = this.path;
    return MediaQuery.withNoTextScaling(
      child: SizedBox(
        width: width,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: LabelPaper.paper,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(color: LabelPaper.edge),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                QrImageView(
                  data: code,
                  size: _qrSize,
                  padding: EdgeInsets.zero,
                  backgroundColor: LabelPaper.paper,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: LabelPaper.ink,
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: LabelPaper.ink,
                  ),
                  semanticsLabel: name,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          color: LabelPaper.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (path != null && path.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          path,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: LabelPaper.mutedInk,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.copyWith(
                          color: LabelPaper.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
