import 'dart:developer' as developer;

typedef LogoutStep = Future<void> Function();

/// Best-effort availability and telemetry cleanup must not prevent the session
/// from being cleared. Session cleanup remains the final required step and its
/// error is allowed to reach the caller.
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

  /// Ends the refresh session on the server; it runs after the steps that
  /// still need this driver's credentials and before they are erased.
  final LogoutStep? _revokeSession;

  /// Clears in-memory state kept for this driver, such as dashboard totals,
  /// account details and the current trip, so the next driver starts clean.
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

    // Queued points belong to this driver; replaying them under the next
    // account's token would attribute them to the wrong person.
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
