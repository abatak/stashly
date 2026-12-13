import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/features/onboarding/data/repositories/onboarding_repository_impl.dart';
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

  test('the provider completes once and stays completed', () async {
    final provider = OnboardingProvider(repository());
    addTearDown(provider.dispose);

    await provider.load();
    expect(provider.isReady, isTrue);
    expect(provider.isCompleted, isFalse);

    await provider.complete();
    expect(provider.isCompleted, isTrue);
    expect(await repository().isCompleted(), isTrue);

    // A new launch reads the saved flag and skips the tour.
    final relaunched = OnboardingProvider(repository());
    addTearDown(relaunched.dispose);
    await relaunched.load();
    expect(relaunched.isCompleted, isTrue);
  });
}
