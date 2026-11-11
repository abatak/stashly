import 'package:flutter/material.dart';

/// Saved language choice. A fresh install starts in [fallback] (English),
/// whatever the device language is, until the user picks another one.
enum LocalePreference {
  en,
  ru,
  de,
  fr,
  zh,
  ja,
  hr;

  static const LocalePreference fallback = LocalePreference.en;

  static const List<LocalePreference> languages = [en, ru, de, fr, zh, ja, hr];

  /// Native language names so the picker is recognizable in any UI language.
  String get nativeName => switch (this) {
    LocalePreference.en => 'English',
    LocalePreference.ru => 'Русский',
    LocalePreference.de => 'Deutsch',
    LocalePreference.fr => 'Français',
    LocalePreference.zh => '中文',
    LocalePreference.ja => '日本語',
    LocalePreference.hr => 'Hrvatski',
  };

  Locale get locale => Locale(name);

  /// Unknown or legacy values (such as the old "system") fall back to English.
  static LocalePreference parse(String value) {
    for (final option in values) {
      if (option.name == value) return option;
    }
    return fallback;
  }
}
