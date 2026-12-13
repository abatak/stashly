import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import '../localizations/app_localizations.dart';

/// Locale-aware labels for dates shown in the UI. Every label uses the
/// device's local time; without a [Locale] they fall back to English.
extension DateTimeLabels on DateTime {
  /// Medium date, for example "Sep 27, 2026" in English.
  String toDateLabel({Locale? locale}) =>
      _format(DateFormat.yMMMd, locale, toLocal());

  /// "Today", "Tomorrow" or [toDateLabel], relative to the local [now].
  String toDayLabel({
    required DateTime now,
    AppLocalizations? l10n,
    Locale? locale,
  }) {
    final local = toLocal();
    final day = DateTime(local.year, local.month, local.day);
    final today = DateTime(now.year, now.month, now.day);
    if (day == today) return l10n?.today ?? 'Today';
    if (day == DateTime(now.year, now.month, now.day + 1)) {
      return l10n?.tomorrow ?? 'Tomorrow';
    }
    return local.toDateLabel(locale: locale);
  }

  /// Time of day, for example "14:05" or "2:05 PM".
  String toTimeLabel({Locale? locale}) =>
      _format(DateFormat.jm, locale, toLocal());

  /// How long ago this was, as short as a list row needs: "now", "5m",
  /// "2h", "3d", then the day and month.
  String toAgeLabel({
    required DateTime now,
    required AppLocalizations l10n,
    Locale? locale,
  }) {
    final age = now.difference(toLocal());
    if (age.inMinutes < 1) return l10n.ageNow;
    if (age.inHours < 1) return l10n.ageMinutes(age.inMinutes);
    if (age.inDays < 1) return l10n.ageHours(age.inHours);
    if (age.inDays < 7) return l10n.ageDays(age.inDays);
    return _format(DateFormat.MMMd, locale, toLocal());
  }
}

final Set<String> _initializedDateLocales = {};

/// Formats with [pattern] in [locale], or in English when the locale's
/// date symbols are not available.
String _format(
  DateFormat Function(String locale) pattern,
  Locale? locale,
  DateTime local,
) {
  final name = locale == null ? 'en' : _localeName(locale);
  _ensureDateSymbols(name);
  try {
    return pattern(name).format(local);
  } on Object {
    _ensureDateSymbols('en');
    return pattern('en').format(local);
  }
}

String _localeName(Locale locale) {
  final country = locale.countryCode;
  if (country != null && country.isNotEmpty) {
    return '${locale.languageCode}_$country';
  }
  return locale.languageCode;
}

void _ensureDateSymbols(String name) {
  if (!_initializedDateLocales.add(name)) return;
  unawaited(initializeDateFormatting(name));
}
