import 'package:dio/dio.dart';

import 'package:foundation/src/errors/exceptions.dart';
import 'package:foundation/src/errors/network_diagnostic.dart';
import 'package:foundation/src/network/bearer_auth_interceptor.dart';
import 'package:foundation/src/network/offset_page.dart';

abstract interface class AuthRemoteDataSource {
  Future<Map<String, dynamic>> postJson(
    String path, {
    required Map<String, dynamic> requestBody,
  });

  Future<Map<String, dynamic>> postData(
    String path, {
    required Map<String, dynamic> requestBody,
  });
}

final class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  AuthRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<Map<String, dynamic>> postJson(
    String path, {
    required Map<String, dynamic> requestBody,
  }) async {
    try {
      // Sign-in and recovery calls run without a session. A rejected
      // password must not be mistaken for an expired session.
      final response = await _dio.post<Object?>(
        path,
        data: requestBody,
        options: Options(
          extra: {skipAuthTokenExtraKey: true, skipAuthRefreshExtraKey: true},
        ),
      );
      final responseData = response.data;
      if (responseData is! Map) {
        throw const DataParsingException(
          message: 'Something went wrong. Try again.',
        );
      }
      try {
        return decodeObjectMap(responseData);
      } on FormatException {
        throw const DataParsingException(
          message: 'Something went wrong. Try again.',
        );
      }
    } on DioException catch (error) {
      throw ServerException(
        statusCode: error.response?.statusCode ?? (_isTimeout(error) ? 504 : 0),
        message: _safeErrorMessage(error),
        diagnostic: NetworkErrorDiagnostic.fromError(error),
      );
    }
  }

  @override
  Future<Map<String, dynamic>> postData(
    String path, {
    required Map<String, dynamic> requestBody,
  }) async {
    final responseBody = await postJson(path, requestBody: requestBody);
    final responseData = responseBody['data'];
    if (responseBody['success'] != true || responseData is! Map) {
      throw const DataParsingException(
        message: 'Something went wrong. Try again.',
      );
    }
    try {
      return decodeObjectMap(responseData);
    } on FormatException {
      throw const DataParsingException(
        message: 'Something went wrong. Try again.',
      );
    }
  }

  String _safeErrorMessage(DioException error) {
    final statusCode = error.response?.statusCode;
    if (statusCode == null) {
      return 'Unable to connect. Try again.';
    }
    if (statusCode >= 500) {
      return 'Sign-in is unavailable. Try again shortly.';
    }
    return switch (statusCode) {
      400 || 422 => 'Check your details and try again.',
      401 || 403 => 'Incorrect email or password.',
      404 => 'This action is unavailable.',
      409 => 'This email is already registered.',
      _ => 'Something went wrong. Try again.',
    };
  }

  bool _isTimeout(DioException error) {
    return error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout;
  }
}
