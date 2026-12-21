import 'package:foundation/src/errors/failure.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'result.freezed.dart';

typedef DomainFailure = Failure;

@freezed
sealed class Result<T, F extends DomainFailure> with _$Result<T, F> {
  const factory Result.ok(T value) = Ok<T, F>;

  const factory Result.err(F failure) = Err<T, F>;

  const Result._();

  bool get isOk => this is Ok<T, F>;

  bool get isErr => this is Err<T, F>;

  R fold<R>(R Function(F failure) onErr, R Function(T value) onOk) {
    return switch (this) {
      Ok<T, F>(value: final value) => onOk(value),
      Err<T, F>(failure: final failure) => onErr(failure),
    };
  }

  T getOrElse(T Function(F failure) onErr) {
    return switch (this) {
      Ok<T, F>(value: final value) => value,
      Err<T, F>(failure: final failure) => onErr(failure),
    };
  }

  Result<U, F> map<U>(U Function(T value) transform) {
    return switch (this) {
      Ok<T, F>(value: final value) => Ok<U, F>(transform(value)),
      Err<T, F>(failure: final failure) => Err<U, F>(failure),
    };
  }

  Result<T, G> mapError<G extends DomainFailure>(
    G Function(F failure) transform,
  ) {
    return switch (this) {
      Ok<T, F>(value: final value) => Ok<T, G>(value),
      Err<T, F>(failure: final failure) => Err<T, G>(transform(failure)),
    };
  }
}
