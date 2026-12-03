import 'dart:io';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:foundation/src/errors/exceptions.dart';

enum RequestRetryPolicy { transientRead }

const requestRetryPolicyExtraKey = 'requestRetryPolicy';
const retryAttemptExtraKey = 'retryAttempt';
const _retryEligibleExtraKey = 'foundation.retry.eligible';

/// Retries after the first attempt; a request is sent at most three times.
const maxRequestRetries = 2;

/// The longest server-requested wait worth holding a request open for.
const maxRetryAfter = Duration(seconds: 10);

typedef RetryDelay = Duration Function(int retryAttempt);

/// Whether [RetryInterceptor] will send this failed request again.
///
/// Other interceptors use it to tell an intermediate attempt from the final
/// outcome, so one flaky request is judged once rather than per attempt.
bool isRetryScheduled(DioException error) {
  final options = error.requestOptions;
  if (options.extra[_retryEligibleExtraKey] != true) return false;
  if (error.error is NetworkCircuitOpenException) return false;
  if (options.cancelToken?.isCancelled ?? false) return false;
  final rawAttempt = options.extra[retryAttemptExtraKey];
  final attempt = rawAttempt is int ? rawAttempt : 0;
  if (attempt >= maxRequestRetries) return false;
  if (_isTransientNetworkError(error)) return true;
  final response = error.response;
  if (response == null ||
      !_retryableStatusCodes.contains(response.statusCode)) {
    return false;
  }
  final retryAfter = _retryAfter(response);
  return retryAfter == null || retryAfter <= maxRetryAfter;
}

const _retryableStatusCodes = {429, 502, 503, 504};

bool _isTransientNetworkError(DioException error) =>
    error.response == null &&
    (error.error is SocketException ||
        switch (error.type) {
          DioExceptionType.connectionError ||
          DioExceptionType.connectionTimeout ||
          DioExceptionType.sendTimeout ||
          DioExceptionType.receiveTimeout => true,
          _ => false,
        });

Duration? _retryAfter(Response<dynamic> response) {
  final rawValue = response.headers.value('retry-after')?.trim();
  if (rawValue == null || rawValue.isEmpty) return null;
  final seconds = int.tryParse(rawValue);
  if (seconds != null) {
    return seconds <= 0 ? Duration.zero : Duration(seconds: seconds);
  }
  try {
    final remaining = HttpDate.parse(rawValue)
        .toUtc()
        .difference(DateTime.now().toUtc());
    return remaining.isNegative ? Duration.zero : remaining;
  } on HttpException {
    return null;
  }
}

class RetryInterceptor(
  this.dio, {
  RetryDelay? retryDelay,
  this._retrySafeReadsByDefault = false,
}) extends Interceptor {
  static final Random _random = Random();

  final Dio dio;
  final bool _retrySafeReadsByDefault;
  final RetryDelay _retryDelay;

  this : _retryDelay = retryDelay ?? _defaultRetryDelay;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // Decided before sending so error interceptors that run earlier than this
    // one can still tell whether a failure will be retried.
    options.extra[_retryEligibleExtraKey] = _isEligible(options);
    handler.next(options);
  }

  bool _isEligible(RequestOptions options) {
    final rawRetryPolicy = options.extra[requestRetryPolicyExtraKey];
    final retryPolicy = rawRetryPolicy is RequestRetryPolicy
        ? rawRetryPolicy
        : null;
    final method = options.method.toUpperCase();
    final isSafeReadMethod = switch (method) {
      'GET' || 'HEAD' || 'OPTIONS' => true,
      _ => false,
    };
    final isRetryableMethod =
        isSafeReadMethod ||
        (method == 'POST' && retryPolicy == RequestRetryPolicy.transientRead);
    final shouldRetry =
        retryPolicy == RequestRetryPolicy.transientRead ||
        (_retrySafeReadsByDefault && isSafeReadMethod);
    return shouldRetry && isRetryableMethod;
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (!isRetryScheduled(err)) return super.onError(err, handler);

    final requestOptions = err.requestOptions;
    final rawAttempt = requestOptions.extra[retryAttemptExtraKey];
    final retryAttempt = rawAttempt is int ? rawAttempt : 0;
    final backoff = _retryDelay(retryAttempt + 1);
    final response = err.response;
    final requested = response == null ? null : _retryAfter(response);
    await Future<void>.delayed(
      requested != null && requested > backoff ? requested : backoff,
    );
    if (requestOptions.cancelToken?.isCancelled ?? false) {
      return super.onError(err, handler);
    }
    final retryOptions = requestOptions.copyWith(
      extra: {...requestOptions.extra, retryAttemptExtraKey: retryAttempt + 1},
    );
    try {
      final response = await dio.fetch<Object?>(retryOptions);
      return handler.resolve(response);
    } on DioException catch (retryError) {
      return handler.next(retryError);
    } catch (unexpectedError, stackTrace) {
      return handler.next(
        DioException(
          requestOptions: retryOptions,
          error: unexpectedError,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  static Duration _defaultRetryDelay(int retryAttempt) {
    final boundedAttempt = retryAttempt.clamp(1, 4);
    final baseMilliseconds = 250 * (1 << (boundedAttempt - 1));
    final jitterMilliseconds = _random.nextInt(126);
    return Duration(milliseconds: baseMilliseconds + jitterMilliseconds);
  }
}
