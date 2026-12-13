import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/app_database.dart';
import 'package:stashly/core/extensions/date_time_extensions.dart';
import 'package:stashly/core/errors/localize_failure.dart';
import 'package:stashly/core/errors/failures.dart';
import 'package:stashly/features/settings/data/repositories/locale_settings_repository_impl.dart';
import 'package:stashly/features/settings/data/models/locale_preference.dart';
import 'package:stashly/features/settings/presentation/providers/locale_settings_provider.dart';
import 'package:stashly/core/localizations/app_localizations.dart';

import '../../helpers/test_app.dart';
import '../../helpers/test_database.dart';

const _locales = [
  Locale('en'),
  Locale('ru'),
  Locale('de'),
  Locale('fr'),
  Locale('zh'),
  Locale('ja'),
  Locale('hr'),
];

void main() {
  test('all seven locales load without missing keys', () {
    for (final locale in _locales) {
      final l10n = lookupAppLocalizations(locale);
      expect(l10n.settings, isNotEmpty, reason: '$locale settings');
      expect(l10n.addItem, isNotEmpty);
      expect(l10n.onboardingRememberTitle, isNotEmpty);
      expect(l10n.itemCount(1), isNotEmpty);
      expect(l10n.itemCount(2), isNotEmpty);
      expect(l10n.deleteItem, isNotEmpty);
      expect(l10n.localeName, locale.languageCode);
    }
  });

  test('ARB files share the same message keys', () {
    final dir = Directory('lib/core/localizations');
    final files = dir
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.arb'))
        .toList();
    expect(files, hasLength(7));
    Set<String>? expected;
    for (final file in files) {
      final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final keys = json.keys.where((key) => !key.startsWith('@')).toSet();
      expected ??= keys;
      expect(
        keys,
        expected,
        reason: '${file.path} keys differ from the template',
      );
    }
  });

  test('unsupported device languages resolve to English', () {
    final resolved = basicLocaleListResolution([
      const Locale('sw'),
    ], AppLocalizations.supportedLocales);
    expect(resolved.languageCode, 'en');
  });

  test('failure messages localize without exposing keys', () {
    final de = lookupAppLocalizations(const Locale('de'));
    expect(localizeFailure(de, const UnknownFailure()), isNot(contains('_')));
    expect(localizeMessage(de, 'Enter a name for the item.'), de.enterItemName);
    expect(localizeMessage(de, 'totally unknown'), 'totally unknown');
  });

  test('Russian and Croatian use real plural forms', () {
    final ru = lookupAppLocalizations(const Locale('ru'));
    expect(ru.itemCount(1), '1 предмет');
    expect(ru.itemCount(2), '2 предмета');
    expect(ru.itemCount(5), '5 предметов');

    final hr = lookupAppLocalizations(const Locale('hr'));
    expect(hr.itemCount(1), contains('stavka'));
    expect(hr.itemCount(2), contains('stavke'));
    expect(hr.itemCount(5), contains('stavki'));
    expect(hr.notes, 'Bilješke');
    expect(hr.skip, 'Preskoči');
    expect(hr.nextPage, contains('ć'));
  });

  test('dates format with the active locale', () {
    final date = DateTime(2026, 9, 27);
    expect(date.toDateLabel(locale: const Locale('en')), contains('2026'));
    expect(date.toDateLabel(locale: const Locale('de')), contains('2026'));
    expect(date.toDateLabel(locale: const Locale('zh')), contains('2026'));
    expect(date.toDateLabel(locale: const Locale('ja')), contains('2026'));
    expect(
      date.toDateLabel(locale: const Locale('en')),
      isNot(date.toDateLabel(locale: const Locale('de'))),
    );
  });

  test('locale preference is persisted', () async {
    final dir = await Directory.systemTemp.createTemp('stashly_locale_');
    addTearDown(() => dir.delete(recursive: true));
    final stored = LocaleSettingsRepositoryImpl(
      documentsDirectory: () async => dir,
    );
    expect(await stored.load(), LocalePreference.en);
    await stored.save(LocalePreference.hr);
    expect(await stored.load(), LocalePreference.hr);

    final provider = LocaleSettingsProvider(stored);
    addTearDown(provider.dispose);
    await provider.load();
    expect(provider.locale, const Locale('hr'));
    await provider.setPreference(LocalePreference.ja);
    expect(provider.locale, const Locale('ja'));
    expect(await stored.load(), LocalePreference.ja);
  });

  group('settings language picker', () {
    late AppDatabase appDatabase;

    setUp(() => appDatabase = createInMemoryAppDatabase());
    tearDown(() => appDatabase.close());

    testWidgets('Settings shows Language and applying Deutsch updates the UI', (
      tester,
    ) async {
      final locales = InMemoryLocaleSettingsRepository();
      await tester.pumpWidget(
        buildTestApp(appDatabase, localeSettingsRepository: locales),
      );
      await tester.pumpAndSettle();

      await openSettings(tester);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Language'), findsWidgets);

      await tester.tap(find.text('Language').last);
      await tester.pumpAndSettle();
      expect(find.text('English'), findsOneWidget);
      expect(find.text('Deutsch'), findsOneWidget);
      expect(find.text('Hrvatski'), findsOneWidget);
      expect(find.text('中文'), findsOneWidget);
      expect(find.text('日本語'), findsOneWidget);

      await tester.tap(find.text('Deutsch'));
      await tester.pumpAndSettle();
      expect(locales.preference, LocalePreference.de);
      expect(find.text('Einstellungen'), findsOneWidget);
      expect(find.text('Sprache'), findsWidgets);
    });

    testWidgets('a fresh install starts in English on a Croatian device', (
      tester,
    ) async {
      tester.platformDispatcher.localesTestValue = const [Locale('hr', 'HR')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);

      await tester.pumpWidget(
        buildTestApp(
          appDatabase,
          localeSettingsRepository: InMemoryLocaleSettingsRepository(),
          onboardingRepository: InMemoryOnboardingRepository(completed: false),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Remember where everything is.'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      expect(find.text('Preskoči'), findsNothing);
    });

    testWidgets('a saved language is restored on a fresh app start', (
      tester,
    ) async {
      final locales = InMemoryLocaleSettingsRepository(LocalePreference.fr);
      await tester.pumpWidget(
        buildTestApp(appDatabase, localeSettingsRepository: locales),
      );
      await tester.pumpAndSettle();
      await openSettings(tester);
      expect(find.text('Paramètres'), findsOneWidget);

      await tester.pumpWidget(
        buildTestApp(
          appDatabase,
          localeSettingsRepository: locales,
          key: UniqueKey(),
        ),
      );
      await tester.pumpAndSettle();
      await openSettings(tester);
      expect(find.text('Paramètres'), findsOneWidget);
    });

    testWidgets('important screens fit a small phone in every language', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final locale in LocalePreference.languages) {
        await tester.pumpWidget(
          buildTestApp(
            appDatabase,
            localeSettingsRepository: InMemoryLocaleSettingsRepository(locale),
            onboardingRepository: InMemoryOnboardingRepository(),
            key: UniqueKey(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$locale home');

        await openSettings(tester);
        expect(tester.takeException(), isNull, reason: '$locale settings');
      }
    });

    testWidgets('German onboarding copy fits a small phone', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildTestApp(
          appDatabase,
          localeSettingsRepository: InMemoryLocaleSettingsRepository(
            LocalePreference.de,
          ),
          onboardingRepository: InMemoryOnboardingRepository(completed: false),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Merken'), findsWidgets);
    });
  });
}
