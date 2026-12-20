import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

void main() {
  test('failures compare by type and message', () {
    expect(const ValidationFailure('Bad'), const ValidationFailure('Bad'));
    expect(
      const ValidationFailure('Bad').hashCode,
      const ValidationFailure('Bad').hashCode,
    );
    expect(
      const ValidationFailure('Bad'),
      isNot(const ValidationFailure('Other')),
    );
    expect(const ValidationFailure('Bad'), isNot(const CacheFailure('Bad')));
  });

  test('network failures also compare by reason', () {
    expect(const NetworkFailure.offline(), const NetworkFailure.offline());
    expect(
      const NetworkFailure.offline('Lost'),
      isNot(const NetworkFailure.connectionInterrupted('Lost')),
    );
  });

  test('server failures also compare by status code', () {
    expect(
      const ServerFailure.withStatusCode('Down', 503),
      const ServerFailure.withStatusCode('Down', 503),
    );
    expect(
      const ServerFailure.withStatusCode('Down', 503),
      isNot(const ServerFailure.withStatusCode('Down', 500)),
    );
  });

  test('results compare by their value or failure', () {
    expect(const Ok<int, Failure>(1), const Ok<int, Failure>(1));
    expect(const Ok<int, Failure>(1), isNot(const Ok<int, Failure>(2)));
    expect(
      const Err<int, Failure>(CacheFailure()),
      const Err<int, Failure>(CacheFailure()),
    );
  });
}
