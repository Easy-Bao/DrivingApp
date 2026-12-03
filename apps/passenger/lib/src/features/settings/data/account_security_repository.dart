import 'package:foundation/foundation.dart';
import 'package:passenger/src/core/session/session_store.dart';

/// Changes the password of, or deletes, the signed-in passenger account.
/// Each call returns a message to show when it fails, or null when it worked.
final class AccountSecurityRepository {
  AccountSecurityRepository({
    required this._client,
    required this._sessionStore,
  });

  final AccountSecurityClient _client;
  final SessionStore _sessionStore;

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final session = await _client.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      // The change signed out the tokens this device held.
      await _sessionStore.saveToken(session.token);
      await _sessionStore.saveRefreshToken(session.refreshToken);
      return null;
    } on AccountSecurityException catch (error) {
      return error.message;
    }
  }

  Future<String?> deleteAccount({required String password}) async {
    try {
      await _client.deleteAccount(password: password);
      return null;
    } on AccountSecurityException catch (error) {
      return error.message;
    }
  }
}
