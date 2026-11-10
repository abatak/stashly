import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/features/onboarding/data/onboarding_repository_impl.dart';
import 'package:stashly/features/onboarding/presentation/providers/onboarding_provider.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('stashly_onboarding_');
  });

  tearDown(() => tempDir.delete(recursive: true));

  OnboardingRepositoryImpl repository() =>
      OnboardingRepositoryImpl(documentsDirectory: () async => tempDir);

  test('a fresh install has not completed onboarding', () async {
    expect(await repository().isCompleted(), isFalse);
  });

  test('complete persists so the next load skips the tour', () async {
    final first = repository();
    await first.complete();
    expect(await repository().isCompleted(), isTrue);
  });

  test('resetOnboarding clears the saved flag', () async {
    final stored = repository();
    await stored.complete();
    await stored.resetOnboarding();
    expect(await repository().isCompleted(), isFalse);
  });

  test('the provider completes and can be reset', () async {
    final provider = OnboardingProvider(repository());
    addTearDown(provider.dispose);

    await provider.load();
    expect(provider.isReady, isTrue);
    expect(provider.isCompleted, isFalse);

    await provider.complete();
    expect(provider.isCompleted, isTrue);
    expect(await repository().isCompleted(), isTrue);

    await provider.resetOnboarding();
    expect(provider.isCompleted, isFalse);
    expect(await repository().isCompleted(), isFalse);
  });
}
