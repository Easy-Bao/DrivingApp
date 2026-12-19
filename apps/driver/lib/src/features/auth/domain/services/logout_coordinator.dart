import 'dart:developer' as developer;

typedef LogoutStep = Future<void> Function();

final class const LogoutCoordinator({
  required this._forceOffline,
  required this._stopTelemetry,
  required this._clearLocationSpool,
  required this._clearSession,
  this._disconnectRealtime,
  this._unregisterPush,
  this._revokeSession,
  this._resetSessionState,
}) {
  final LogoutStep _forceOffline;
  final LogoutStep _stopTelemetry;
  final LogoutStep _clearLocationSpool;
  final LogoutStep _clearSession;
  final LogoutStep? _disconnectRealtime;
  final LogoutStep? _unregisterPush;
  final LogoutStep? _revokeSession;
  final LogoutStep? _resetSessionState;

  Future<void> logout() async {
    final steps = <(String, LogoutStep?)>[
      ('clear driver availability', _forceOffline),
      ('stop driver telemetry', _stopTelemetry),
      ('disconnect driver realtime socket', _disconnectRealtime),
      ('clear queued driver locations', _clearLocationSpool),
      ('remove this phone from push notifications', _unregisterPush),
      ('end the driver session on the server', _revokeSession),
      ('clear signed-in driver state', _resetSessionState),
    ];
    for (final (action, step) in steps) {
      if (step == null) continue;
      try {
        await step();
      } catch (error, stackTrace) {
        developer.log(
          'Unable to $action during logout.',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    await _clearSession();
  }
}
