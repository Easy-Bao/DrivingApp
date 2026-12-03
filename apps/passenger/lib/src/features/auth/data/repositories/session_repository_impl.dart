import 'package:foundation/foundation.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/core/session/storage_keys.dart';
import 'package:passenger/src/features/auth/domain/entities/session.dart';
import 'package:passenger/src/features/auth/domain/repositories/session_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class SessionRepositoryImpl implements SessionRepository {
  SessionRepositoryImpl({
    required this._secureSessionService,
    required this._preferences,
    this._remoteRevoker,
  });

  final SessionStore _secureSessionService;
  final SharedPreferences _preferences;
  final RemoteSessionRevoker? _remoteRevoker;

  @override
  Future<Result<Session, Failure>> restoreSession() async {
    try {
      final token = await _secureSessionService.readToken();
      final passengerId = await _secureSessionService.readPassengerId();
      final normalizedToken = token?.trim() ?? '';
      final normalizedPassengerId = passengerId?.trim() ?? '';
      if (normalizedToken.isEmpty || normalizedPassengerId.isEmpty) {
        return const Ok(Session.guest());
      }
      return Ok(
        Session.authenticated(
          passengerId: normalizedPassengerId,
          passengerName:
              _preferences.getString(StorageKeys.passengerName) ?? '',
        ),
      );
    } catch (_) {
      return const Err(
        CacheFailure('Unable to restore the passenger session.'),
      );
    }
  }

  @override
  Future<Result<Session, Failure>> signOut() async {
    final revoker = _remoteRevoker;
    if (revoker != null) {
      try {
        await revoker.revoke(await _secureSessionService.readRefreshToken());
      } catch (_) {
        // Local sign-out proceeds even when the stored token cannot be read.
      }
    }
    return clearSession();
  }

  @override
  Future<Result<Session, Failure>> clearSession() async {
    try {
      await Future.wait([
        _secureSessionService.clearAll(),
        for (final key in StorageKeys.profileCacheKeys)
          _preferences.remove(key),
      ]);
      return const Ok(Session.guest());
    } catch (_) {
      return const Err(CacheFailure('Unable to clear the passenger session.'));
    }
  }
}
