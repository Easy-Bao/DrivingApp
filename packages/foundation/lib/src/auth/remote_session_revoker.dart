import 'dart:async';

import 'package:dio/dio.dart';
import 'package:foundation/src/auth/endpoints.dart';

/// The client must not carry the bearer refresh interceptor, or a 401 here
/// would start a refresh during sign-out.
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
    } catch (_) {}
  }
}
