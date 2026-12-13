import 'package:flutter/material.dart';

import '../../../../core/localizations/app_localizations.dart';

/// What screen readers hear when the search state changes.
String searchResultsAnnouncement({
  required bool isIdle,
  required bool isLoading,
  required bool isError,
  required int resultCount,
  String? errorMessage,
  AppLocalizations? l10n,
}) {
  if (isIdle) return '';
  if (isLoading) return l10n?.searching ?? 'Searching';
  if (isError) {
    return errorMessage ?? l10n?.searchDidNotWork ?? 'Search didn’t work';
  }
  if (resultCount == 0) return l10n?.noItemsFound ?? 'No items found';
  return l10n?.searchResultsFound(resultCount) ??
      (resultCount == 1 ? '1 result found' : '$resultCount results found');
}

/// Hidden live region so result and status changes are announced once.
class AccessibilityLiveRegion extends StatelessWidget {
  const AccessibilityLiveRegion(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      container: true,
      label: label,
      child: const SizedBox(width: 1, height: 1),
    );
  }
}
