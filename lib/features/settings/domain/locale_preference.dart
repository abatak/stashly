import 'package:flutter/material.dart';

/// Saved language choice. [system] follows the device when supported.
enum LocalePreference {
  system,
  en,
  ru,
  de,
  fr,
  zh,
  ja,
  hr;

  static const List<LocalePreference> languages = [en, ru, de, fr, zh, ja, hr];

  /// Native language names so the picker is recognizable in any UI language.
  String get nativeName => switch (this) {
    LocalePreference.system => '',
    LocalePreference.en => 'English',
    LocalePreference.ru => 'Русский',
    LocalePreference.de => 'Deutsch',
    LocalePreference.fr => 'Français',
    LocalePreference.zh => '中文',
    LocalePreference.ja => '日本語',
    LocalePreference.hr => 'Hrvatski',
  };

  Locale? get locale => this == LocalePreference.system ? null : Locale(name);

  static LocalePreference parse(String value) {
    for (final option in values) {
      if (option.name == value) return option;
    }
    return LocalePreference.system;
  }
}
