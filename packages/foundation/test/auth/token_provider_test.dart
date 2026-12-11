import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

void main() {
  test('refreshes an expired access token before transport use', () async {
    final oldToken = _jwt(
      DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
    );
    final newToken = _jwt(
      DateTime.now().toUtc().add(const Duration(minutes: 15)),
    );
    var accessToken = oldToken;
    var storedRefreshToken = 'refresh-1';
    var refreshRequests = 0;

    final refreshClient = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = _ResponseAdapter((options) {
        refreshRequests++;
        expect(options.path, '/api/v1/auth/refresh');
        return ResponseBody.fromString(
          jsonEncode({
            'data': {'token': newToken, 'refreshToken': 'refresh-2'},
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

    final provider = RefreshableTokenProvider(
      readAccessToken: () async => accessToken,
      readRefreshToken: () async => storedRefreshToken,
      saveAccessToken: (value) async => accessToken = value,
      saveRefreshToken: (value) async => storedRefreshToken = value,
      clearSession: () async {},
      refreshClient: refreshClient,
    );

    expect(await provider.getToken(), newToken);
    expect(accessToken, newToken);
    expect(storedRefreshToken, 'refresh-2');
    expect(refreshRequests, 1);
  });

  test('does not refresh a token outside the refresh window', () async {
    final token = _jwt(DateTime.now().toUtc().add(const Duration(minutes: 15)));
    var refreshRequests = 0;
    final refreshClient = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = _ResponseAdapter((_) {
        refreshRequests++;
        return ResponseBody.fromString('{}', 500);
      });

    final provider = RefreshableTokenProvider(
      readAccessToken: () async => token,
      readRefreshToken: () async => 'refresh-1',
      saveAccessToken: (_) async {},
      saveRefreshToken: (_) async {},
      clearSession: () async {},
      refreshClient: refreshClient,
    );

    expect(await provider.getToken(), token);
    expect(refreshRequests, 0);
  });

  test('clears the session when the refresh token is rejected', () async {
    var clearCount = 0;
    final refreshClient = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = _ResponseAdapter((_) {
        return ResponseBody.fromString('Unauthorized', 401);
      });

    final provider = RefreshableTokenProvider(
      readAccessToken: () async => 'expired-token',
      readRefreshToken: () async => 'refresh-1',
      saveAccessToken: (_) async {},
      saveRefreshToken: (_) async {},
      clearSession: () async => clearCount++,
      refreshClient: refreshClient,
    );

    expect(await provider.refreshAccessToken(), isNull);
    expect(clearCount, 1);
  });

  test('backs off after refresh is rate limited', () async {
    var refreshRequests = 0;
    var clearCount = 0;
    final refreshClient = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = _ResponseAdapter((_) {
        refreshRequests++;
        return ResponseBody.fromString(
          'Too many requests',
          429,
          headers: {
            'retry-after': ['60'],
          },
        );
      });

    final provider = RefreshableTokenProvider(
      readAccessToken: () async => 'expired-token',
      readRefreshToken: () async => 'refresh-1',
      saveAccessToken: (_) async {},
      saveRefreshToken: (_) async {},
      clearSession: () async => clearCount++,
      refreshClient: refreshClient,
    );

    expect(await provider.refreshAccessToken(), isNull);
    expect(await provider.refreshAccessToken(), isNull);
    expect(refreshRequests, 1);
    expect(clearCount, 0);
  });

  group('Retry-After on a rate-limited refresh', () {
    Future<int> requestsAfterTwoRefreshes(String retryAfter) async {
      var refreshRequests = 0;
      final refreshClient =
          Dio(BaseOptions(baseUrl: 'https://api.example.test'))
            ..httpClientAdapter = _ResponseAdapter((_) {
              refreshRequests++;
              return ResponseBody.fromString(
                'Too many requests',
                429,
                headers: {
                  'retry-after': [retryAfter],
                },
              );
            });
      final provider = RefreshableTokenProvider(
        readAccessToken: () async => 'expired-token',
        readRefreshToken: () async => 'refresh-1',
        saveAccessToken: (_) async {},
        saveRefreshToken: (_) async {},
        clearSession: () async {},
        refreshClient: refreshClient,
        refreshFailureCooldown: Duration.zero,
      );
      await provider.refreshAccessToken();
      await provider.refreshAccessToken();
      return refreshRequests;
    }

    test('waits until an HTTP date in the future', () async {
      final later = DateTime.now().toUtc().add(const Duration(minutes: 2));
      expect(await requestsAfterTwoRefreshes(HttpDate.format(later)), 1);
    });

    test('falls back to the default cooldown for unreadable values', () async {
      expect(await requestsAfterTwoRefreshes('soon'), 2);
      expect(await requestsAfterTwoRefreshes('0'), 2);
    });
  });

  test('defers session expiration when an active mission is in flight, and flushes after mission ends', () async {
    var clearCount = 0;
    var sessionExpiredCalled = false;
    var isMissionActive = true;

    final refreshClient = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = _ResponseAdapter((_) {
        return ResponseBody.fromString('Unauthorized', 401);
      });

    final provider = RefreshableTokenProvider(
      readAccessToken: () async => 'expired-token',
      readRefreshToken: () async => 'refresh-1',
      saveAccessToken: (_) async {},
      saveRefreshToken: (_) async {},
      clearSession: () async => clearCount++,
      refreshClient: refreshClient,
      hasActiveMission: () => isMissionActive,
      onSessionExpired: () => sessionExpiredCalled = true,
    );

    expect(await provider.refreshAccessToken(), isNull);

    expect(clearCount, 0);
    expect(sessionExpiredCalled, false);
    expect(provider.isDeferredExpiryPending, true);

    isMissionActive = false;
    await provider.flushDeferredExpiry();

    expect(clearCount, 1);
    expect(sessionExpiredCalled, true);
    expect(provider.isDeferredExpiryPending, false);
  });

  test('coalesces concurrent refresh attempts into one network call', () async {
    var refreshCalls = 0;
    final refreshClient = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = _ResponseAdapter((_) {
        refreshCalls++;
        return ResponseBody.fromString(
          jsonEncode({
            'data': {'token': 'rotated-token', 'refreshToken': 'refresh-2'},
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
    addTearDown(() => refreshClient.close(force: true));

    final provider = RefreshableTokenProvider(
      readAccessToken: () async => 'expired-token',
      readRefreshToken: () async => 'refresh-1',
      saveAccessToken: (_) async {},
      saveRefreshToken: (_) async {},
      clearSession: () async {},
      refreshClient: refreshClient,
    );

    final results = await Future.wait([
      provider.refreshAccessToken(),
      provider.refreshAccessToken(),
      provider.refreshAccessToken(),
    ]);

    expect(results, ['rotated-token', 'rotated-token', 'rotated-token']);
    expect(refreshCalls, 1);
  });

  test('fails safe to defer expiry if active mission checker throws and resets cleanly', () async {
    var clearCount = 0;
    final refreshClient = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = _ResponseAdapter((_) {
        return ResponseBody.fromString('Unauthorized', 401);
      });
    addTearDown(() => refreshClient.close(force: true));

    final provider = RefreshableTokenProvider(
      readAccessToken: () async => 'expired-token',
      readRefreshToken: () async => 'refresh-1',
      saveAccessToken: (_) async {},
      saveRefreshToken: (_) async {},
      clearSession: () async => clearCount++,
      refreshClient: refreshClient,
      hasActiveMission: () => throw StateError('checker failure'),
    );

    expect(await provider.refreshAccessToken(), isNull);
    expect(clearCount, 0);
    expect(provider.isDeferredExpiryPending, isTrue);

    provider.reset();
    expect(provider.isDeferredExpiryPending, isFalse);
  });

  test('reports a later expiry again once reset for a new sign-in', () async {
    var expiries = 0;
    final provider = RefreshableTokenProvider(
      readAccessToken: () async => null,
      readRefreshToken: () async => null,
      saveAccessToken: (_) async {},
      saveRefreshToken: (_) async {},
      clearSession: () async {},
      onSessionExpired: () async => expiries++,
      refreshClient: Dio(BaseOptions(baseUrl: 'https://api.example.test')),
    );

    await provider.refreshAccessToken();
    await provider.refreshAccessToken();
    expect(expiries, 1);

    provider.reset();
    await provider.refreshAccessToken();
    expect(expiries, 2);
  });

  test(
    'uses a token another isolate stored while waiting to refresh',
    () async {
      final expired = _jwt(
        DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
      );
      final refreshedElsewhere = _jwt(
        DateTime.now().toUtc().add(const Duration(minutes: 15)),
      );
      var accessToken = expired;
      var refreshCalls = 0;
      final refreshClient =
          Dio(BaseOptions(baseUrl: 'https://api.example.test'))
            ..httpClientAdapter = _ResponseAdapter((_) {
              refreshCalls++;
              return ResponseBody.fromString('Unauthorized', 401);
            });
      addTearDown(() => refreshClient.close(force: true));

      final provider = RefreshableTokenProvider(
        readAccessToken: () async => accessToken,
        readRefreshToken: () async => 'refresh-1',
        saveAccessToken: (value) async => accessToken = value,
        saveRefreshToken: (_) async {},
        clearSession: () async => fail('must not sign out'),
        refreshClient: refreshClient,
        refreshLock: _PeerRefreshesFirst(
          () => accessToken = refreshedElsewhere,
        ),
      );

      expect(await provider.getToken(), refreshedElsewhere);
      expect(refreshCalls, 0);
    },
  );

  test('still refreshes under the lock when no other isolate did', () async {
    var refreshCalls = 0;
    final refreshClient = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
      ..httpClientAdapter = _ResponseAdapter((_) {
        refreshCalls++;
        return ResponseBody.fromString(
          jsonEncode({
            'data': {'token': 'rotated-token', 'refreshToken': 'refresh-2'},
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
    addTearDown(() => refreshClient.close(force: true));

    final provider = RefreshableTokenProvider(
      readAccessToken: () async => 'rejected-token',
      readRefreshToken: () async => 'refresh-1',
      saveAccessToken: (_) async {},
      saveRefreshToken: (_) async {},
      clearSession: () async {},
      refreshClient: refreshClient,
      refreshLock: _PeerRefreshesFirst(() {}),
    );

    expect(await provider.refreshAccessToken(), 'rotated-token');
    expect(refreshCalls, 1);
  });
}

String _jwt(DateTime expiresAt) {
  String encode(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');

  return '${encode({'alg': 'none', 'typ': 'JWT'})}.${encode({'exp': expiresAt.millisecondsSinceEpoch ~/ 1000})}.signature';
}

final class _ResponseAdapter(this._handler) implements HttpClientAdapter {
  final ResponseBody Function(RequestOptions options) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async => _handler(options);

  @override
  void close({bool force = false}) {}
}

final class _PeerRefreshesFirst(this._peerRefresh) implements RefreshLock {
  final void Function() _peerRefresh;

  @override
  Future<T> run<T>(Future<T> Function() action) async {
    _peerRefresh();
    return action();
  }
}
