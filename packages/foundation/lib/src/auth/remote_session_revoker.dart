import 'dart:async';

import 'package:dio/dio.dart';
import 'package:foundation/src/auth/endpoints.dart';

/// Ends the refresh session on the server when the user signs out, so the
/// refresh token left on a lost or shared device cannot mint new sessions.
///
/// Sign-out must still work offline, so the call is bounded by a short
/// timeout and every failure is ignored; local session data is cleared by the
/// caller either way. The client must not carry the bearer refresh
/// interceptor, or a 401 here would start a refresh during sign-out.
class const RemoteSessionRevoker(
  this._client, {
  this._timeout = const Duration(seconds: 3),
}) {
  final Dio _client;
  final Duration _timeout;

  Future<void> revoke(String? refreshToken) async {
    final token = refreshToken?.trim() ?? '';
    if (token.isEmpty) return;
    try {
      await _client
          .post<void>(
            AuthEndpoints.logout,
            data: <String, String>{'refreshToken': token},
            options: Options(sendTimeout: _timeout, receiveTimeout: _timeout),
          )
          .timeout(_timeout);
    } catch (_) {
      // Best effort: the local session is cleared regardless.
    }
  }
}
