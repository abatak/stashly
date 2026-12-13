import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../localizations/app_localizations.dart';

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
