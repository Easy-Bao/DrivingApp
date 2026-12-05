import 'dart:async';

import 'package:foundation/foundation.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';

final class PassengerRealtimeLifecycle({
  required this._sessionBloc,
  required this._lifecycleCoordinator,
  required this._client,
}) {
  final SessionBloc _sessionBloc;
  final AppLifecycleCoordinator _lifecycleCoordinator;
  final RealtimeWebSocketClient _client;
  late final StreamSubscription<SessionState> _sessionSubscription;
  late final StreamSubscription<AppLifecycleStatus> _lifecycleSubscription;
  String? _connectedPassengerId;

  this {
    _sessionSubscription = _sessionBloc.stream.listen((_) => _sync());
    _lifecycleSubscription = _lifecycleCoordinator.changes.listen(
      (_) => _sync(),
    );
    _sync();
  }

  void _sync() {
    final session = _sessionBloc.state;
    final passengerId =
        _lifecycleCoordinator.isForeground && session is AuthenticatedSession
        ? session.passengerId
        : null;
    if (_connectedPassengerId == passengerId) return;
    if (_connectedPassengerId != null) unawaited(_client.stop());
    _connectedPassengerId = passengerId;
    if (passengerId != null) unawaited(_client.start());
  }

  Future<void> dispose() async {
    await Future.wait([
      _sessionSubscription.cancel(),
      _lifecycleSubscription.cancel(),
      _client.stop(),
    ]);
  }
}
