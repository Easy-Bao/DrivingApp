import 'dart:developer' as developer;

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
    this._unregisterPush,
  });

  final SessionStore _secureSessionService;
  final SharedPreferences _preferences;
  final RemoteSessionRevoker? _remoteRevoker;
  final Future<void> Function()? _unregisterPush;

  @override
  Future<Result<Session, Failure>> restoreSession() async {
    try {
      await Future.wait(StorageKeys.legacyProfileKeys.map(_preferences.remove));
      final token = (await _secureSessionService.readToken())?.trim() ?? '';
      final normalizedPassengerId =
          (await _secureSessionService.readPassengerId())?.trim() ?? '';
      if (token.isEmpty || normalizedPassengerId.isEmpty) {
        return const Ok(Session.guest());
      }
      final profile = await _secureSessionService.readProfile(
        normalizedPassengerId,
      );
      return Ok(
        Session.authenticated(
          passengerId: normalizedPassengerId,
          passengerName: SafeParse.toStringValue(profile['name']),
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
    try {
      await _unregisterPush?.call();
    } catch (error, stackTrace) {
      developer.log(
        'Unable to remove this phone from push notifications during sign out.',
        error: error,
        stackTrace: stackTrace,
      );
    }
    final revoker = _remoteRevoker;
    if (revoker != null) {
      try {
        await revoker.revoke(await _secureSessionService.readRefreshToken());
      } catch (error, stackTrace) {
        developer.log(
          'Unable to end the passenger session on the server during sign out.',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    return clearSession();
  }

  @override
  Future<Result<Session, Failure>> clearSession() async {
    try {
      await Future.wait([
        _secureSessionService.clearAll(),
        for (final key in _preferences.getKeys().where(
          StorageKeys.isProfileCacheKey,
        ))
          _preferences.remove(key),
      ]);
      return const Ok(Session.guest());
    } catch (_) {
      return const Err(CacheFailure('Unable to clear the passenger session.'));
    }
  }
}
