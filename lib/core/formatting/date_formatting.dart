import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';

final Set<String> _initializedDateLocales = {};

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

/// Locale-aware medium date, for example "Sep 27, 2026" in English.
String formatDate(DateTime date, {Locale? locale}) {
  final local = date.toLocal();
  final name = locale == null ? 'en' : _localeName(locale);
  _ensureDateSymbols(name);
  try {
    return DateFormat.yMMMd(name).format(local);
  } on Object {
    _ensureDateSymbols('en');
    return DateFormat.yMMMd('en').format(local);
  }
}

/// "Today", "Tomorrow" or [formatDate], relative to the local [now].
String describeDay(
  DateTime date, {
  required DateTime now,
  AppLocalizations? l10n,
  Locale? locale,
}) {
  final local = date.toLocal();
  final day = DateTime(local.year, local.month, local.day);
  final today = DateTime(now.year, now.month, now.day);
  if (day == today) return l10n?.today ?? 'Today';
  if (day == DateTime(now.year, now.month, now.day + 1)) {
    return l10n?.tomorrow ?? 'Tomorrow';
  }
  return formatDate(local, locale: locale);
}

/// Locale-aware time of day, for example "14:05" or "2:05 PM".
String formatTime(DateTime date, {Locale? locale}) {
  final local = date.toLocal();
  final name = locale == null ? 'en' : _localeName(locale);
  _ensureDateSymbols(name);
  try {
    return DateFormat.jm(name).format(local);
  } on Object {
    _ensureDateSymbols('en');
    return DateFormat.jm('en').format(local);
  }
}
