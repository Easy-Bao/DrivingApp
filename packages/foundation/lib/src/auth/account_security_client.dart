import 'package:dio/dio.dart';

final class AccountSecurityException implements Exception {
  const AccountSecurityException(this.message);

  final String message;

  @override
  String toString() => 'AccountSecurityException: $message';
}

final class AccountSecurityClient {
  AccountSecurityClient(this._dio);

  static const changePasswordPath = '/api/v1/users/me/password';
  static const accountPath = '/api/v1/users/me';

  final Dio _dio;

  Future<({String token, String refreshToken})> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final response = await _dio.patch<Object?>(
        changePasswordPath,
        data: {
          'current_password': currentPassword,
          'new_password': newPassword,
        },
      );
      final body = response.data;
      final data = body is Map ? body['data'] : null;
      final token = data is Map ? data['token'] : null;
      final refreshToken = data is Map ? data['refreshToken'] : null;
      if (token is! String ||
          token.isEmpty ||
          refreshToken is! String ||
          refreshToken.isEmpty) {
        throw const AccountSecurityException(
          'Could not change your password. Try again.',
        );
      }
      return (token: token, refreshToken: refreshToken);
    } on DioException catch (error) {
      throw AccountSecurityException(switch (error.response?.statusCode) {
        422 => 'Your current password is incorrect.',
        400 => 'Use at least 8 characters, different from your current one.',
        403 => 'Your account has been suspended.',
        429 => 'Too many attempts. Try again later.',
        null => 'Unable to connect. Try again.',
        _ => 'Could not change your password. Try again.',
      });
    }
  }

  Future<void> deleteAccount({required String password}) async {
    try {
      await _dio.delete<Object?>(
        accountPath,
        data: {'current_password': password},
      );
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      throw AccountSecurityException(switch (status) {
        422 => 'Your password is incorrect.',
        409 => _conflictMessage(error.response?.data),
        403 => 'Your account has been suspended.',
        429 => 'Too many attempts. Try again later.',
        null => 'Unable to connect. Try again.',
        _ => 'Could not delete your account. Try again.',
      });
    }
  }

  static String _conflictMessage(Object? body) {
    final message = body is Map ? body['message'] : null;
    if (message is String && message.toLowerCase().contains('wallet')) {
      return 'Settle your wallet balance first.';
    }
    return 'Finish or cancel your current ride or request first.';
  }
}
