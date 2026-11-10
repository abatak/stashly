import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/error/failures.dart';
import 'package:stashly/features/startup/domain/repositories/app_startup_repository.dart';
import 'package:stashly/features/startup/presentation/providers/app_startup_provider.dart';

class _FakeStartupRepository implements AppStartupRepository {
  _FakeStartupRepository({this.failure});

  Failure? failure;
  int calls = 0;

  @override
  Future<void> initializeLocalStorage() async {
    calls++;
    final failure = this.failure;
    if (failure != null) throw failure;
  }
}

void main() {
  test('starts idle', () {
    final provider = AppStartupProvider(_FakeStartupRepository());

    expect(provider.status, AppStartupStatus.idle);
    expect(provider.errorMessage, isNull);
  });

  test('reports ready when local storage opens', () async {
    final provider = AppStartupProvider(_FakeStartupRepository());
    final observedStatuses = <AppStartupStatus>[];
    provider.addListener(() => observedStatuses.add(provider.status));

    await provider.initialize();

    expect(observedStatuses, [
      AppStartupStatus.loading,
      AppStartupStatus.ready,
    ]);
    expect(provider.errorMessage, isNull);
  });

  test('exposes the failure message when local storage fails', () async {
    final provider = AppStartupProvider(
      _FakeStartupRepository(failure: const DatabaseFailure()),
    );

    await provider.initialize();

    expect(provider.status, AppStartupStatus.error);
    expect(provider.errorMessage, const DatabaseFailure().message);
  });

  test('clears the previous error when retrying successfully', () async {
    final repository = _FakeStartupRepository(failure: const DatabaseFailure());
    final provider = AppStartupProvider(repository);

    await provider.initialize();
    repository.failure = null;
    await provider.initialize();

    expect(provider.status, AppStartupStatus.ready);
    expect(provider.errorMessage, isNull);
    expect(repository.calls, 2);
  });
}
