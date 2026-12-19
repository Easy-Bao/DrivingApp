import 'dart:async';

import 'package:google_sign_in/google_sign_in.dart';

final class GoogleSignInUnavailableException implements Exception {
  const GoogleSignInUnavailableException([this.cause]);

  final Object? cause;

  @override
  String toString() => 'GoogleSignInUnavailableException: $cause';
}

abstract interface class GoogleIdTokenSource {
  Future<String?> pickAccount();
}

final class PluginGoogleIdTokenSource implements GoogleIdTokenSource {
  PluginGoogleIdTokenSource([this._override]);

  final GoogleSignIn? _override;
  Future<void>? _initialization;

  GoogleSignIn get _plugin => _override ?? GoogleSignIn.instance;

  @override
  Future<String?> pickAccount() async {
    try {
      await (_initialization ??= _plugin.initialize().catchError((
        Object error,
      ) {
        _initialization = null;
        throw error;
      }));
      if (!_plugin.supportsAuthenticate()) {
        throw const GoogleSignInUnavailableException('unsupported platform');
      }
      final account = await _plugin.authenticate();
      final idToken = account.authentication.idToken?.trim() ?? '';
      unawaited(_plugin.signOut().catchError((Object _) {}));
      if (idToken.isEmpty) {
        throw const GoogleSignInUnavailableException('missing ID token');
      }
      return idToken;
    } on GoogleSignInException catch (error) {
      return switch (error.code) {
        GoogleSignInExceptionCode.canceled ||
        GoogleSignInExceptionCode.interrupted => null,
        _ => throw GoogleSignInUnavailableException(error),
      };
    } on GoogleSignInUnavailableException {
      rethrow;
    } catch (error) {
      throw GoogleSignInUnavailableException(error);
    }
  }
}

final class GoogleProfileRequest {
  const GoogleProfileRequest({required this.email, required this.name});

  final String email;
  final String name;

  static GoogleProfileRequest? fromResponse(Map<String, dynamic> response) {
    final data = switch (response['data']) {
      final Map<dynamic, dynamic> wrapped => wrapped,
      _ => response,
    };
    if (data['needsProfile'] != true) return null;
    return GoogleProfileRequest(
      email: '${data['email'] ?? ''}'.trim(),
      name: '${data['name'] ?? ''}'.trim(),
    );
  }
}
