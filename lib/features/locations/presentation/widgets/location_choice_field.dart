import 'package:flutter/material.dart';

import '../../../../core/accessibility/app_accessibility.dart';
import '../../../../core/l10n/app_l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/location.dart';
import '../../domain/location_path_format.dart';

/// Tappable location value on add/edit forms.
class LocationChoiceField extends StatelessWidget {
  const LocationChoiceField({
    required this.labelText,
    required this.path,
    required this.onTap,
    this.enabled = true,
    this.emptyText,
    super.key,
  });

  final String labelText;
  final List<Location> path;
  final VoidCallback? onTap;
  final bool enabled;
  final String? emptyText;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final empty = emptyText ?? l10n.chooseALocation;
    final spoken = path.isEmpty ? empty : spokenPath(path.map((l) => l.name));
    final visual = path.isEmpty ? empty : formatLocationPath(path);
    return Semantics(
      button: true,
      enabled: enabled,
      label: l10n.locationChoiceLabel(labelText, spoken),
      hint: l10n.opensLocationPicker,
      excludeSemantics: true,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: labelText,
            suffixIcon: const Icon(Icons.chevron_right),
          ),
          child: Text(visual, maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }
}
