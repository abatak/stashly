import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../l10n/app_localizations.dart';

/// Spoken location trail, e.g. "Home, Office, Desk".
String spokenPath(Iterable<String> names) => names.join(', ');

/// One announcement for an item row or search hit.
String itemSemanticsLabel({
  required String name,
  String? locationPath,
  String? notes,
  Iterable<String> tags = const [],
  String? addedOn,
  String? status,
  AppLocalizations? l10n,
}) {
  final parts = <String>[name];
  if (status != null && status.isNotEmpty) {
    parts.add(l10n?.itemSemanticsStatus(status) ?? 'Status: $status');
  }
  if (locationPath != null && locationPath.isNotEmpty) {
    parts.add(
      l10n?.itemSemanticsLocation(locationPath) ?? 'Location: $locationPath',
    );
  }
  if (notes != null && notes.isNotEmpty) {
    parts.add(l10n?.itemSemanticsNotes(notes) ?? 'Notes: $notes');
  }
  final tagList = [
    for (final tag in tags)
      if (tag.trim().isNotEmpty) tag.trim(),
  ];
  if (tagList.isNotEmpty) {
    final joined = tagList.join(', ');
    parts.add(l10n?.itemSemanticsTags(joined) ?? 'Tags: $joined');
  }
  if (addedOn != null && addedOn.isNotEmpty) {
    parts.add(l10n?.itemSemanticsAdded(addedOn) ?? 'Added $addedOn');
  }
  return parts.join('. ');
}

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

/// Uses [Duration.zero] when the user asked for reduced motion.
Duration motionAware(BuildContext context, Duration duration) {
  final disable = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  return disable ? Duration.zero : duration;
}

void announceAction(BuildContext context, String message) {
  final view = View.maybeOf(context);
  if (view == null) return;
  final direction = Directionality.maybeOf(context) ?? TextDirection.ltr;
  unawaited(SemanticsService.sendAnnouncement(view, message, direction));
}

/// Progress that screen readers can name, instead of an unlabeled spinner.
class AccessibleProgress extends StatelessWidget {
  const AccessibleProgress({this.label = 'Loading', super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: const Center(child: CircularProgressIndicator.adaptive()),
    );
  }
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
