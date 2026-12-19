import 'package:driver/src/features/auth/domain/services/logout_coordinator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('clears the session even when best-effort cleanup fails', () async {
    final completedSteps = <String>[];
    final coordinator = LogoutCoordinator(
      forceOffline: () async {
        completedSteps.add('offline');
        throw StateError('availability unavailable');
      },
      stopTelemetry: () async {
        completedSteps.add('telemetry');
        throw StateError('telemetry unavailable');
      },
      disconnectRealtime: () async {
        completedSteps.add('realtime');
        throw StateError('socket unavailable');
      },
      clearLocationSpool: () async {
        completedSteps.add('spool');
        throw StateError('storage unavailable');
      },
      unregisterPush: () async {
        completedSteps.add('push');
        throw StateError('offline');
      },
      revokeSession: () async {
        completedSteps.add('revoke');
        throw StateError('offline');
      },
      resetSessionState: () async {
        completedSteps.add('reset');
        throw StateError('cubit closed');
      },
      clearSession: () async => completedSteps.add('session'),
    );

    await coordinator.logout();

    expect(completedSteps, [
      'offline',
      'telemetry',
      'realtime',
      'spool',
      'push',
      'revoke',
      'reset',
      'session',
    ]);
  });

  test('skips optional steps that are not provided', () async {
    final completedSteps = <String>[];
    final coordinator = LogoutCoordinator(
      forceOffline: () async => completedSteps.add('offline'),
      stopTelemetry: () async => completedSteps.add('telemetry'),
      clearLocationSpool: () async => completedSteps.add('spool'),
      clearSession: () async => completedSteps.add('session'),
    );

    await coordinator.logout();

    expect(completedSteps, ['offline', 'telemetry', 'spool', 'session']);
  });
}
