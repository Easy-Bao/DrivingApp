import 'package:dio/dio.dart';
import 'package:foundation/foundation.dart';
import 'package:passenger/src/features/booking/domain/failures/booking_failures.dart';

const bookingPausedCode = 'booking_paused';
const notEnoughSeatsCode = 'not_enough_seats';

BookingPausedFailure? bookingPausedFailureFrom(Object error) {
  if (error is! DioException) return null;
  final response = error.response;
  if (response?.statusCode != 403) return null;
  final data = response?.data;
  if (data is! Map || data['code'] != bookingPausedCode) return null;
  final message = data['message'];
  if (message is String && message.trim().isNotEmpty) {
    return BookingPausedFailure(message.trim());
  }
  return const BookingPausedFailure();
}

NotEnoughSeatsFailure? notEnoughSeatsFailureFrom(Object error) {
  if (error is! DioException || error.response?.statusCode != 409) return null;
  final data = error.response?.data;
  return data is Map && data['code'] == notEnoughSeatsCode
      ? const NotEnoughSeatsFailure()
      : null;
}

Failure mapBookingFailure(
  Object error, {
  required String permissionMessage,
  required String timeoutMessage,
  required String networkMessage,
  required String serverMessage,
  Failure? validationFailure,
  String? conflictMessage,
  String? parsingMessage,
  bool handleAuth = true,
  bool handleCache = false,
}) {
  if (error is DioException) {
    final statusCode = error.response?.statusCode;
    if (handleAuth && statusCode == 401) {
      return const AuthFailure('Your session has expired. Sign in again.');
    }
    if (statusCode == 403) {
      return ServerFailure.withStatusCode(permissionMessage, 403);
    }
    if ((statusCode == 400 || statusCode == 422) && validationFailure != null) {
      return validationFailure;
    }
    if (statusCode == 409 && conflictMessage != null) {
      return ServerFailure.withStatusCode(conflictMessage, 409);
    }
    if (statusCode == null) {
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return ServerFailure.withStatusCode(timeoutMessage, 504);
      }
      return NetworkFailure(networkMessage);
    }
    return ServerFailure.withStatusCode(serverMessage, statusCode);
  }
  if (error is ServerException) {
    if (handleAuth && error.statusCode == 401) {
      return const AuthFailure('Your session has expired. Sign in again.');
    }
    if (error.statusCode == 403) {
      return ServerFailure.withStatusCode(permissionMessage, 403);
    }
    if ((error.statusCode == 400 || error.statusCode == 422) &&
        validationFailure != null) {
      return validationFailure;
    }
    return FailureMapper.fromException(error, serverMessage: serverMessage);
  }
  if (error is FormatException || error is DataParsingException) {
    return ValidationFailure(
      parsingMessage ?? 'Something went wrong. Try again.',
    );
  }
  if (handleCache && error is CacheException) {
    return FailureMapper.fromException(error);
  }
  return ServerFailure(serverMessage);
}
