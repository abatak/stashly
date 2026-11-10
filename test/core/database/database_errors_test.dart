import 'package:flutter_test/flutter_test.dart';
import 'package:stashly/core/database/database_errors.dart';
import 'package:stashly/core/error/failures.dart';

void main() {
  test('keeps domain failures as they are', () async {
    await expectLater(
      guardDatabaseCall(
        () async => throw const ValidationFailure('Enter a name.'),
        logName: 'Test',
        failureMessage: 'Stashly could not save the location.',
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('turns unexpected errors into a user-facing database failure', () async {
    await expectLater(
      guardDatabaseCall(
        () async => throw const FormatException('bad row'),
        logName: 'Test',
        failureMessage: 'Stashly could not load the location.',
      ),
      throwsA(
        isA<DatabaseFailure>().having(
          (failure) => failure.message,
          'message',
          'Stashly could not load the location.',
        ),
      ),
    );
  });
}
