import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:foundation/src/auth/endpoints.dart';
import 'package:foundation/src/auth/refresh_lock.dart';
import 'package:foundation/src/network/bearer_auth_interceptor.dart';
import 'package:foundation/src/network/offset_page.dart';

final class RefreshableTokenProvider({
  required Future<String?> Function() readAccessToken,
  required Future<String?> Function() readRefreshToken,
  required Future<void> Function(String token) saveAccessToken,
  required Future<void> Function(String token) saveRefreshToken,
  required Future<void> Function() clearSession,
  Dio? refreshClient,
  FutureOr<void> Function()? onSessionExpired,
  FutureOr<bool> Function()? hasActiveMission,
  Duration refreshSkew = const Duration(seconds: 30),
  Duration refreshFailureCooldown = const Duration(seconds: 5),
  RefreshLock? refreshLock,
}) {
  final Future<String?> Function() _readAccessToken = readAccessToken;
  final Future<String?> Function() _readRefreshToken = readRefreshToken;
  final Future<void> Function(String token) _saveAccessToken = saveAccessToken;
  final Future<void> Function(String token) _saveRefreshToken =
      saveRefreshToken;
  final Future<void> Function() _clearSession = clearSession;
  final Dio? _refreshClient = refreshClient;
  final FutureOr<void> Function()? _onSessionExpired = onSessionExpired;
  FutureOr<bool> Function()? _hasActiveMission = hasActiveMission;
  final Duration _refreshSkew = refreshSkew;
  final Duration _refreshFailureCooldown = refreshFailureCooldown;
  final RefreshLock? _refreshLock = refreshLock;

  Future<String?>? _refreshInFlight;
  DateTime? _refreshBlockedUntil;
  bool _sessionExpiryNotified = false;
  bool _deferredExpiryPending = false;

  static const Duration _maxRetryAfter = Duration(minutes: 5);

  bool get isDeferredExpiryPending => _deferredExpiryPending;

  void reset() {
    _refreshBlockedUntil = null;
    _sessionExpiryNotified = false;
    _deferredExpiryPending = false;
  }

  // ignore: use_setters_to_change_properties
  void registerActiveMissionChecker(FutureOr<bool> Function() checker) {
    _hasActiveMission = checker;
  }

  Future<String?> peekToken() => _storedAccessToken();

  Future<String?> getToken() async {
    final pendingRefresh = _refreshInFlight;
    if (pendingRefresh != null) return pendingRefresh;

    final token = await _storedAccessToken();
    if (token != null && _isUsable(token)) return token;
    if (token == null && await _storedRefreshToken() == null) return null;
    return refreshAccessToken();
  }

  Future<String?> refreshAccessToken() {
    final pending = _refreshInFlight;
    if (pending != null) return pending;
    final blockedUntil = _refreshBlockedUntil;
    if (blockedUntil != null && _now().isBefore(blockedUntil)) {
      return Future<String?>.value(null);
    }

    late final Future<String?> trackedRefresh;
    trackedRefresh = _performRefresh().whenComplete(() {
      if (identical(_refreshInFlight, trackedRefresh)) {
        _refreshInFlight = null;
      }
    });
    _refreshInFlight = trackedRefresh;
    return trackedRefresh;
  }

  Future<String?> _performRefresh() async {
    final refreshClient = _refreshClient;
    if (refreshClient == null) return null;
    final lock = _refreshLock;
    if (lock == null) return _refreshWith(refreshClient);
    if (await _storedRefreshToken() == null) {
      await _expireSession();
      return null;
    }

    final accessTokenBefore = await _storedAccessToken();
    return lock.run(() async {
      final current = await _storedAccessToken();
      if (current != null &&
          current != accessTokenBefore &&
          _isUsable(current)) {
        _markRefreshed();
        return current;
      }
      return _refreshWith(refreshClient);
    });
  }

  Future<String?> _storedAccessToken() async =>
      _nonEmpty(await _readAccessToken());

  Future<String?> _storedRefreshToken() async =>
      _nonEmpty(await _readRefreshToken());

  String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  DateTime _now() => DateTime.now().toUtc();

  bool _isUsable(String token) {
    final expiresAt = _readExpiry(token);
    return expiresAt == null || expiresAt.isAfter(_now().add(_refreshSkew));
  }

  void _markRefreshed() {
    _refreshBlockedUntil = null;
    _sessionExpiryNotified = false;
    _deferredExpiryPending = false;
  }

  void _blockRefreshFor(Duration duration) {
    _refreshBlockedUntil = _now().add(duration);
  }

  Future<String?> _refreshWith(Dio refreshClient) async {
    final refreshToken = await _storedRefreshToken();
    if (refreshToken == null) {
      await _expireSession();
      return null;
    }

    try {
      final response = await refreshClient.post<Object?>(
        AuthEndpoints.refresh,
        data: {'refreshToken': refreshToken},
        options: Options(
          extra: {skipAuthTokenExtraKey: true, skipAuthRefreshExtraKey: true},
        ),
      );
      final payload = _extractPayload(response.data);
      final accessToken = _stringValue(payload?['token']).trim();
      if (accessToken.isEmpty) {
        await _expireSession();
        return null;
      }

      final rotatedRefreshToken = _stringValue(payload?['refreshToken']).trim();
      // The server has already retired the old refresh token. Store its
      // replacement first: losing the access token only costs one more
      // refresh, but losing the refresh token signs the user out.
      await _saveRefreshToken(
        rotatedRefreshToken.isEmpty ? refreshToken : rotatedRefreshToken,
      );
      await _saveAccessToken(accessToken);
      _markRefreshed();
      return accessToken;
    } on DioException catch (error) {
      switch (error.response?.statusCode) {
        case 429:
          _blockRefreshFor(_retryAfter(error));
        case 401 || 403:
          await _expireSession();
          if (_deferredExpiryPending) _blockRefreshFor(_refreshFailureCooldown);
        default:
          _blockRefreshFor(_refreshFailureCooldown);
      }
      return null;
    } catch (_) {
      _blockRefreshFor(_refreshFailureCooldown);
      return null;
    }
  }

  Map<String, dynamic>? _extractPayload(Object? responseData) {
    if (responseData is! Map) return null;
    try {
      final root = decodeObjectMap(responseData);
      final data = root['data'];
      if (data is Map) return decodeObjectMap(data);
      return root;
    } on FormatException {
      return null;
    }
  }

  Future<void> _expireSession() async {
    final checker = _hasActiveMission;
    if (checker != null) {
      var inProgress = true;
      try {
        inProgress = await checker();
      } catch (_) {
        inProgress = true;
      }
      if (inProgress) {
        _deferredExpiryPending = true;
        return;
      }
    }
    _deferredExpiryPending = false;
    try {
      await _clearSession();
    } catch (_) {}
    if (_sessionExpiryNotified) return;
    _sessionExpiryNotified = true;
    try {
      await _onSessionExpired?.call();
    } catch (_) {}
  }

  Future<void> flushDeferredExpiry() async {
    if (!_deferredExpiryPending) return;
    _sessionExpiryNotified = false;
    await _expireSession();
  }

  Duration _retryAfter(DioException error) {
    final rawValue = _nonEmpty(error.response?.headers.value('retry-after'));
    if (rawValue == null) return _refreshFailureCooldown;
    final seconds = int.tryParse(rawValue);
    final wait = seconds != null
        ? Duration(seconds: seconds)
        : _untilHttpDate(rawValue);
    if (wait == null || wait <= Duration.zero) return _refreshFailureCooldown;
    return wait > _maxRetryAfter ? _maxRetryAfter : wait;
  }

  Duration? _untilHttpDate(String value) {
    try {
      return HttpDate.parse(value).toUtc().difference(_now());
    } on HttpException {
      return null;
    }
  }

  DateTime? _readExpiry(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (payload is! Map) return null;
      final rawExpiry = payload['exp'];
      final seconds = rawExpiry is num
          ? rawExpiry.toDouble()
          : double.tryParse(rawExpiry?.toString() ?? '');
      if (seconds == null || !seconds.isFinite) return null;
      return DateTime.fromMillisecondsSinceEpoch(
        (seconds * 1000).round(),
        isUtc: true,
      );
    } catch (_) {
      return null;
    }
  }

  String _stringValue(Object? value) => value?.toString() ?? '';
}
