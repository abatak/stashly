import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/async/parallel.dart';
import 'package:stashly/core/error/failures.dart';

void main() {
  test('returns every result in order', () async {
    final (a, b, c) = await parallel3(
      Future.value(1),
      Future.value('two'),
      Future.value(3.0),
    );
    expect((a, b, c), (1, 'two', 3.0));
  });

  test('rethrows the failure itself, not a wrapper', () async {
    await expectLater(
      parallel2(
        Future.value(1),
        Future<int>.error(const DatabaseFailure('broken')),
      ),
      throwsA(isA<DatabaseFailure>()),
    );
  });
}
