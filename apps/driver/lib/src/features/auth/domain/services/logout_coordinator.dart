import 'dart:developer' as developer;

typedef LogoutStep = Future<void> Function();

final class const LogoutCoordinator({
  required this._forceOffline,
  required this._stopTelemetry,
  required this._clearLocationSpool,
  required this._clearSession,
  this._disconnectRealtime,
  this._revokeSession,
  this._resetSessionState,
}) {
  final LogoutStep _forceOffline;
  final LogoutStep _stopTelemetry;
  final LogoutStep _clearLocationSpool;
  final LogoutStep _clearSession;
  final LogoutStep? _disconnectRealtime;
  final LogoutStep? _revokeSession;
  final LogoutStep? _resetSessionState;

  Future<void> logout() async {
    try {
      await _forceOffline();
    } catch (error, stackTrace) {
      developer.log(
        'Unable to clear driver availability during logout.',
        error: error,
        stackTrace: stackTrace,
      );
    }

    try {
      await _stopTelemetry();
    } catch (error, stackTrace) {
      developer.log(
        'Unable to stop driver telemetry during logout.',
        error: error,
        stackTrace: stackTrace,
      );
    }

    final disconnectRealtime = _disconnectRealtime;
    if (disconnectRealtime != null) {
      try {
        await disconnectRealtime();
      } catch (error, stackTrace) {
        developer.log(
          'Unable to disconnect driver realtime socket during logout.',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }

    try {
      await _clearLocationSpool();
    } catch (error, stackTrace) {
      developer.log(
        'Unable to clear queued driver locations during logout.',
        error: error,
        stackTrace: stackTrace,
      );
    }

    final revokeSession = _revokeSession;
    if (revokeSession != null) {
      try {
        await revokeSession();
      } catch (error, stackTrace) {
        developer.log(
          'Unable to end the driver session on the server during logout.',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }

    final resetSessionState = _resetSessionState;
    if (resetSessionState != null) {
      try {
        await resetSessionState();
      } catch (error, stackTrace) {
        developer.log(
          'Unable to clear signed-in driver state during logout.',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }

    await _clearSession();
  }
}
