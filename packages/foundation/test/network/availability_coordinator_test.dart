import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

void main() {
  test('an isolated failure does not claim the connection is unavailable', () {
    final coordinator = NetworkAvailabilityCoordinator();
    addTearDown(coordinator.dispose);
    coordinator.recordFailure();
    expect(coordinator.status, NetworkAvailabilityStatus.degraded);
    expect(coordinator.status.hasAvailabilityWarning, isFalse);
    expect(coordinator.status.isConnectionUnavailable, isFalse);
    coordinator.recordFailure();
    expect(coordinator.status.isConnectionUnavailable, isFalse);
    coordinator.recordFailure();
    expect(coordinator.status.hasAvailabilityWarning, isTrue);
    expect(coordinator.status.isConnectionUnavailable, isTrue);
  });

  test('fresh failures after a recovery still open the circuit', () {
    final coordinator = NetworkAvailabilityCoordinator();
    addTearDown(coordinator.dispose);
    final generation = coordinator.successGeneration;
    coordinator.recordSuccess();
    coordinator.recordFailure(requestGeneration: generation);
    expect(coordinator.status, NetworkAvailabilityStatus.available);
    for (var failure = 0; failure < 3; failure++) {
      coordinator.recordFailure(
        requestGeneration: coordinator.successGeneration,
      );
    }
    expect(coordinator.status, NetworkAvailabilityStatus.unavailable);
    expect(coordinator.isCircuitOpen, isTrue);
  });

  test(
    'late concurrent timeouts cannot override newer server reachability',
    () {
      final coordinator = NetworkAvailabilityCoordinator();
      addTearDown(coordinator.dispose);
      final interceptor = NetworkAvailabilityInterceptor(coordinator);
      final oldRequests = [
        RequestOptions(path: '/trips'),
        RequestOptions(path: '/stats'),
      ];
      for (final request in oldRequests) {
        interceptor.onRequest(request, RequestInterceptorHandler());
      }
      final recent = RequestOptions(path: '/presence');
      interceptor.onRequest(recent, RequestInterceptorHandler());
      interceptor.onResponse(
        Response<dynamic>(requestOptions: recent, statusCode: 200),
        ResponseInterceptorHandler(),
      );
      for (final request in oldRequests) {
        interceptor.onError(
          DioException(
            requestOptions: request,
            type: DioExceptionType.receiveTimeout,
          ),
          // ignore: invalid_use_of_protected_member
          ErrorInterceptorHandler()..future.ignore(),
        );
      }
      expect(coordinator.status, NetworkAvailabilityStatus.available);
      expect(coordinator.isCircuitOpen, isFalse);
    },
  );

  test('emits one status event per availability transition', () async {
    final now = DateTime(2026, 8, 31);
    final coordinator = NetworkAvailabilityCoordinator(
      failureThreshold: 2,
      cooldown: const Duration(seconds: 5),
      now: () => now,
    );
    final statuses = <NetworkAvailabilityStatus>[];
    final subscription = coordinator.changes.listen(statuses.add);
    addTearDown(() async {
      await subscription.cancel();
      await coordinator.dispose();
    });

    coordinator.recordFailure();
    coordinator.recordFailure();
    coordinator.recordFailure();
    coordinator.recordSuccess();

    expect(statuses, [
      NetworkAvailabilityStatus.degraded,
      NetworkAvailabilityStatus.unavailable,
      NetworkAvailabilityStatus.available,
    ]);
  });

  test('opens the circuit and admits one half-open probe after cooldown', () {
    var now = DateTime(2026, 8, 31);
    final coordinator = NetworkAvailabilityCoordinator(
      failureThreshold: 1,
      cooldown: const Duration(seconds: 5),
      now: () => now,
    );
    addTearDown(coordinator.dispose);

    expect(coordinator.tryAcquireRequest(), isTrue);
    coordinator.recordFailure();
    expect(coordinator.isCircuitOpen, isTrue);
    expect(coordinator.tryAcquireRequest(), isFalse);

    now = now.add(const Duration(seconds: 6));
    expect(coordinator.tryAcquireRequest(), isTrue);
    expect(coordinator.tryAcquireRequest(), isFalse);

    coordinator.recordSuccess();
    expect(coordinator.status, NetworkAvailabilityStatus.available);
    expect(coordinator.tryAcquireRequest(), isTrue);
  });

  test(
    'http server error releases the probe and reports service unavailability',
    () {
      var now = DateTime(2026);
      final coordinator = NetworkAvailabilityCoordinator(
        failureThreshold: 1,
        now: () => now,
      );
      addTearDown(coordinator.dispose);
      final interceptor = NetworkAvailabilityInterceptor(coordinator);
      coordinator.recordFailure();
      now = now.add(const Duration(seconds: 6));
      expect(coordinator.tryAcquireRequest(), isTrue);

      final request = RequestOptions(path: '/');
      interceptor.onError(
        DioException(
          requestOptions: request,
          response: Response<dynamic>(requestOptions: request, statusCode: 500),
          type: DioExceptionType.badResponse,
        ),
        // ignore: invalid_use_of_protected_member
        ErrorInterceptorHandler()..future.ignore(),
      );

      expect(coordinator.tryAcquireRequest(), isTrue);
      expect(coordinator.status, NetworkAvailabilityStatus.serviceUnavailable);
    },
  );

  test(
    'Dio rejects circuit-open requests without another adapter attempt',
    () async {
      var attempts = 0;
      final coordinator = NetworkAvailabilityCoordinator(
        failureThreshold: 1,
        cooldown: const Duration(minutes: 1),
      );
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
        ..httpClientAdapter = _FailingHttpClientAdapter(() => attempts++)
        ..interceptors.add(NetworkAvailabilityInterceptor(coordinator));
      addTearDown(() async {
        dio.close(force: true);
        await coordinator.dispose();
      });

      await expectLater(
        dio.get<void>('/api/v1/dashboard'),
        throwsA(isA<DioException>()),
      );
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

      expect(attempts, 1);
    },
  );

  test(
    'circuit-open rejection retains connectionRefused diagnostic category',
    () async {
      final coordinator = NetworkAvailabilityCoordinator(
        failureThreshold: 1,
        cooldown: const Duration(minutes: 1),
      );
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
        ..httpClientAdapter = _FailingHttpClientAdapter(
          () {},
          innerError: const SocketException(
            'Connection refused',
            osError: OSError('Connection refused', 111),
          ),
        )
        ..interceptors.add(NetworkAvailabilityInterceptor(coordinator));
      addTearDown(() async {
        dio.close(force: true);
        await coordinator.dispose();
      });

      await expectLater(
        dio.get<void>('/api/v1/rides'),
        throwsA(isA<DioException>()),
      );
      await expectLater(
        dio.get<void>('/api/v1/rides'),
        throwsA(
          isA<DioException>().having(
            (error) => (error.error as NetworkCircuitOpenException).category,
            'circuit category',
            NetworkErrorCategory.connectionRefused,
          ),
        ),
      );
    },
  );

  test(
    'normalizes parameterized 5xx endpoints and expires stale service failures',
    () {
      var now = DateTime(2026, 8, 31, 12);
      final coordinator = NetworkAvailabilityCoordinator(
        serviceFailureTtl: const Duration(seconds: 30),
        now: () => now,
      );
      addTearDown(coordinator.dispose);

      final failReq = RequestOptions(
        baseUrl: 'https://api.example.test',
        path: '/api/v1/rides/42/cancel',
        method: 'POST',
      );
      coordinator.recordResponse(
        Response<dynamic>(requestOptions: failReq, statusCode: 503),
      );
      expect(coordinator.status, NetworkAvailabilityStatus.serviceUnavailable);

      // A successful call to another ride ID on the same route clears it.
      final okReq = RequestOptions(
        baseUrl: 'https://api.example.test',
        path: '/api/v1/rides/99/cancel',
        method: 'POST',
      );
      coordinator.recordResponse(
        Response<dynamic>(requestOptions: okReq, statusCode: 200),
      );
      expect(coordinator.status, NetworkAvailabilityStatus.available);

      // Unretried 5xx failures also expire after serviceFailureTtl.
      coordinator.recordResponse(
        Response<dynamic>(requestOptions: failReq, statusCode: 502),
      );
      expect(coordinator.status, NetworkAvailabilityStatus.serviceUnavailable);
      now = now.add(const Duration(seconds: 31));
      coordinator.recordSuccess();
      expect(coordinator.status, NetworkAvailabilityStatus.available);
    },
  );

  test('recovers a stalled half-open probe after probeTimeout', () {
    var now = DateTime(2026, 8, 31, 12);
    final coordinator = NetworkAvailabilityCoordinator(
      failureThreshold: 1,
      cooldown: const Duration(seconds: 5),
      probeTimeout: const Duration(seconds: 30),
      now: () => now,
    );
    addTearDown(coordinator.dispose);

    coordinator.recordFailure();
    now = now.add(const Duration(seconds: 6));
    expect(coordinator.tryAcquireRequest(), isTrue);
    expect(coordinator.tryAcquireRequest(), isFalse);

    now = now.add(const Duration(seconds: 31));
    expect(coordinator.tryAcquireRequest(), isTrue);
  });
}

class _FailingHttpClientAdapter(this.onAttempt, {this.innerError})
    implements HttpClientAdapter {
  final void Function() onAttempt;
  final Object? innerError;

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
      error: innerError,
    );
  }

  @override
  void close({bool force = false}) {}
}
