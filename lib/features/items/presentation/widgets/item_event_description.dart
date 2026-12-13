import 'package:flutter/material.dart';

import '../../../../core/extensions/date_time_extensions.dart';
import '../../../../core/localizations/app_localizations.dart';
import '../../data/models/item_event.dart';

/// Icon, one-line title and optional detail line for a history event.
typedef ItemEventDescription = ({IconData icon, String title, String? detail});

ItemEventDescription describeItemEvent(
  ItemEvent event, {
  required AppLocalizations l10n,
  required Locale locale,
}) {
  final until = event.until;
  return switch (event.kind) {
    ItemEventKind.created => (
      icon: Icons.add_circle_outline,
      title: event.toPath == null
          ? l10n.historyCreatedNoPath
          : l10n.historyCreated(event.toPath!),
      detail: null,
    ),
    ItemEventKind.moved => (
      icon: Icons.drive_file_move_outline,
      title: l10n.historyMoved(event.toPath ?? '—'),
      detail: event.fromPath == null
          ? null
          : l10n.historyMovedFrom(event.fromPath!),
    ),
    ItemEventKind.lent => (
      icon: Icons.outbox_outlined,
      title: l10n.historyLent(event.person ?? '—'),
      detail: until == null
          ? null
          : l10n.lentUntilDate(until.toDateLabel(locale: locale)),
    ),
    ItemEventKind.returned => (
      icon: Icons.assignment_return_outlined,
      title: l10n.historyReturned,
      detail: null,
    ),
    ItemEventKind.missing => (
      icon: Icons.help_outline,
      title: l10n.historyMissing,
      detail: null,
    ),
    ItemEventKind.found => (
      icon: Icons.check_circle_outline,
      title: l10n.historyFound,
      detail: null,
    ),
    ItemEventKind.trashed => (
      icon: Icons.delete_outline,
      title: l10n.historyTrashed,
      detail: null,
    ),
    ItemEventKind.restored => (
      icon: Icons.restore,
      title: l10n.historyRestored,
      detail: null,
    ),
  };
}
