import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

void main() {
  test(
    'a read that recovers on its last retry leaves the connection healthy',
    () async {
      // A low threshold shows retries are not counted as separate failures.
      final coordinator = NetworkAvailabilityCoordinator(failureThreshold: 2);
      addTearDown(coordinator.dispose);
      final statuses = [0, 0, 200];
      var attempts = 0;
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
        ..httpClientAdapter = _ScriptedHttpClientAdapter((options) {
          final status = statuses[attempts++];
          if (status == 0) {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionTimeout,
            );
          }
          return ResponseBody.fromString('{}', status);
        });
      dio.interceptors
        ..add(NetworkAvailabilityInterceptor(coordinator))
        ..add(
          RetryInterceptor(
            dio,
            retrySafeReadsByDefault: true,
            retryDelay: (_) => Duration.zero,
          ),
        );

      final response = await dio.get<Object?>('/api/v1/trips');

      expect(response.statusCode, 200);
      expect(attempts, 3);
      expect(coordinator.isCircuitOpen, isFalse);
      expect(coordinator.status, isNot(NetworkAvailabilityStatus.unavailable));
    },
  );

  test('retries a read through a brief server outage', () async {
    final statuses = [503, 502, 200];
    var attempts = 0;
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = _ScriptedHttpClientAdapter(
        (_) async => ResponseBody.fromString('{}', statuses[attempts++]),
      );
    dio.interceptors.add(
      RetryInterceptor(
        dio,
        retrySafeReadsByDefault: true,
        retryDelay: (_) => Duration.zero,
      ),
    );

    final response = await dio.get<Object?>('/api/v1/trips');

    expect(response.statusCode, 200);
    expect(attempts, 3);
  });

  test('does not wait out a long server-requested delay', () async {
    var attempts = 0;
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = _ScriptedHttpClientAdapter((_) async {
        attempts++;
        return ResponseBody.fromString(
          '{}',
          429,
          headers: {
            'retry-after': ['120'],
          },
        );
      });
    dio.interceptors.add(
      RetryInterceptor(
        dio,
        retrySafeReadsByDefault: true,
        retryDelay: (_) => Duration.zero,
      ),
    );

    await expectLater(
      dio.get<Object?>('/api/v1/trips'),
      throwsA(isA<DioException>()),
    );
    expect(attempts, 1);
  });

  test('ordinary failed reads are attempted once', () async {
    var attempts = 0;
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = _FailingHttpClientAdapter(() => attempts++);
    dio.interceptors.add(RetryInterceptor(dio));

    await expectLater(
      dio.get<void>('/api/v1/dashboard'),
      throwsA(isA<DioException>()),
    );

    expect(attempts, 1);
  });

  test('explicit transient reads retain bounded recovery', () async {
    var attempts = 0;
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = _FailingHttpClientAdapter(() => attempts++);
    dio.interceptors.add(
      RetryInterceptor(dio, retryDelay: (_) => Duration.zero),
    );

    await expectLater(
      dio.get<void>(
        '/api/v1/bootstrap',
        options: Options(
          extra: {requestRetryPolicyExtraKey: RequestRetryPolicy.transientRead},
        ),
      ),
      throwsA(isA<DioException>()),
    );

    expect(attempts, 3);
  });

  test(
    'app clients can opt ordinary safe reads into bounded recovery',
    () async {
      var attempts = 0;
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
        ..httpClientAdapter = _FailingHttpClientAdapter(() => attempts++);
      dio.interceptors.add(
        RetryInterceptor(
          dio,
          retrySafeReadsByDefault: true,
          retryDelay: (_) => Duration.zero,
        ),
      );

      await expectLater(
        dio.get<void>('/api/v1/dashboard'),
        throwsA(isA<DioException>()),
      );

      expect(attempts, 3);
    },
  );

  test('safe-read defaults do not retry ordinary mutations', () async {
    var attempts = 0;
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = _FailingHttpClientAdapter(() => attempts++);
    dio.interceptors.add(
      RetryInterceptor(
        dio,
        retrySafeReadsByDefault: true,
        retryDelay: (_) => Duration.zero,
      ),
    );

    await expectLater(
      dio.post<void>('/api/v1/bids'),
      throwsA(isA<DioException>()),
    );

    expect(attempts, 1);
  });

  test(
    'request metrics count retry attempts and the successful outcome',
    () async {
      final metrics = HttpRequestMetrics();
      final adapter = _RecoveringHttpClientAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
        ..httpClientAdapter = adapter;
      dio.interceptors.add(RequestMetricsInterceptor(metrics));
      dio.interceptors.add(
        RetryInterceptor(
          dio,
          retrySafeReadsByDefault: true,
          retryDelay: (_) => Duration.zero,
        ),
      );

      final response = await dio.get<Map<String, dynamic>>('/api/v1/rides/42');

      expect(response.statusCode, 200);
      expect(adapter.attempts, 2);
      expect(adapter.requestIds, hasLength(2));
      expect(adapter.requestIds.toSet(), hasLength(1));
      expect(adapter.requestIds.first, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(metrics.snapshot(), [
        isA<HttpRequestMetric>()
            .having((metric) => metric.count, 'attempt count', 2)
            .having((metric) => metric.retryCount, 'retry count', 1)
            .having((metric) => metric.successCount, 'success count', 1),
      ]);
    },
  );

  test('explicit read-only POSTs retain bounded recovery', () async {
    var attempts = 0;
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = _FailingHttpClientAdapter(() => attempts++);
    dio.interceptors.add(
      RetryInterceptor(dio, retryDelay: (_) => Duration.zero),
    );

    await expectLater(
      dio.post<void>(
        '/api/v1/location/route',
        options: Options(
          extra: {requestRetryPolicyExtraKey: RequestRetryPolicy.transientRead},
        ),
      ),
      throwsA(isA<DioException>()),
    );

    expect(attempts, 3);
  });

  test(
    'forwards the retry HTTP failure instead of the stale initial error',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
        ..httpClientAdapter = _NetworkThenHttpErrorAdapter();
      dio.interceptors.add(
        RetryInterceptor(
          dio,
          retrySafeReadsByDefault: true,
          retryDelay: (_) => Duration.zero,
        ),
      );

      await expectLater(
        dio.get<void>('/api/v1/dashboard'),
        throwsA(
          isA<DioException>().having(
            (error) => error.response?.statusCode,
            'status code',
            503,
          ),
        ),
      );
    },
  );

  test('does not retry requests rejected by an open circuit breaker', () async {
    var attempts = 0;
    final coordinator = NetworkAvailabilityCoordinator(
      failureThreshold: 1,
      cooldown: const Duration(minutes: 1),
    );
    coordinator.recordFailure();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = _FailingHttpClientAdapter(() => attempts++);
    dio.interceptors
      ..add(NetworkAvailabilityInterceptor(coordinator))
      ..add(
        RetryInterceptor(
          dio,
          retrySafeReadsByDefault: true,
          retryDelay: (_) => Duration.zero,
        ),
      );
    addTearDown(() async {
      dio.close(force: true);
      await coordinator.dispose();
    });

    await expectLater(
      dio.get<void>('/api/v1/dashboard'),
      throwsA(
        isA<DioException>().having(
          (error) => error.error,
          'error',
          isA<NetworkCircuitOpenException>(),
        ),
      ),
    );
    expect(attempts, 0);
  });

  test('does not retry after a CancelToken is cancelled', () async {
    var attempts = 0;
    final cancelToken = CancelToken();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = _FailingHttpClientAdapter(() {
        attempts++;
        cancelToken.cancel('aborted');
      });
    dio.interceptors.add(
      RetryInterceptor(
        dio,
        retrySafeReadsByDefault: true,
        retryDelay: (_) => Duration.zero,
      ),
    );
    addTearDown(() => dio.close(force: true));

    await expectLater(
      dio.get<void>('/api/v1/dashboard', cancelToken: cancelToken),
      throwsA(isA<DioException>()),
    );
    expect(attempts, 1);
  });
}

class _NetworkThenHttpErrorAdapter implements HttpClientAdapter {
  int attempts = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) {
    attempts++;
    if (attempts == 1) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    throw DioException.badResponse(
      statusCode: 503,
      requestOptions: options,
      response: Response<void>(requestOptions: options, statusCode: 503),
    );
  }

  @override
  void close({bool force = false}) {}
}

class _ScriptedHttpClientAdapter(this.respond) implements HttpClientAdapter {
  final FutureOr<ResponseBody> Function(RequestOptions options) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async => respond(options);

  @override
  void close({bool force = false}) {}
}

class _FailingHttpClientAdapter(this.onAttempt) implements HttpClientAdapter {
  final void Function() onAttempt;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) {
    onAttempt();
    throw DioException(
      requestOptions: options,
      type: DioExceptionType.connectionError,
    );
  }

  @override
  void close({bool force = false}) {}
}

class _RecoveringHttpClientAdapter implements HttpClientAdapter {
  int attempts = 0;
  final requestIds = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    attempts++;
    final requestId = options.headers['X-Request-ID'];
    if (requestId is String) requestIds.add(requestId);
    if (attempts == 1) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    return ResponseBody.fromString(
      '{}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
