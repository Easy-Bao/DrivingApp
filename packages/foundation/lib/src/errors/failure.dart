import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:foundation/src/errors/exceptions.dart';
import 'package:foundation/src/errors/network_diagnostic.dart';
import 'package:foundation/src/network/logging_interceptor.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

enum ErrorType {
  network,
  server,
  unauthorized,
  validation,
  location,
  configuration,
  unknown,
}

enum NetworkFailureReason {
  serverUnreachable,
  offline,
  dnsLookup,
  tlsHandshake,
  connectionInterrupted,
}

class AppFailure {
  const AppFailure({
    required this.userMessage,
    required this.type,
    this.title,
    this.actionText,
    this.technicalLog,
    this.stackTrace,
  });

  final String? title;
  final String userMessage;
  final String? actionText;
  final ErrorType type;
  final Object? technicalLog;
  final StackTrace? stackTrace;

  factory AppFailure.fromException(Object error, [StackTrace? stackTrace]) {
    final diagnostic = NetworkErrorDiagnostic.fromError(error);
    _logTechnicalError(error, diagnostic, stackTrace);

    AppFailure createFailure({
      required ErrorType type,
      required String userMessage,
      String? title,
      String? actionText,
    }) {
      return AppFailure(
        title: title,
        userMessage: userMessage,
        actionText: actionText,
        type: type,
        technicalLog: error,
        stackTrace: stackTrace,
      );
    }

    if (error is ConfigurationException) {
      return createFailure(
        title: 'Unable to open the app',
        userMessage: 'Update the app or try again later.',
        type: ErrorType.configuration,
      );
    }

    if (error is NetworkFailure) {
      return _fromNetworkReason(error.reason, createFailure);
    }

    if (error is BusinessRuleFailure) {
      return createFailure(
        title: 'Action unavailable',
        userMessage: error.message,
        actionText: 'Review',
        type: ErrorType.validation,
      );
    }

    final statusCode = _statusCodeFor(error);
    if (statusCode != null) {
      return _fromStatusCode(statusCode, createFailure);
    }

    final diagnosticFailure = _fromDiagnostic(
      diagnostic.category,
      createFailure,
    );
    if (diagnosticFailure != null) {
      return diagnosticFailure;
    }

    if (error is ValidationFailure) {
      return createFailure(
        title: 'Check your details',
        userMessage: error.message,
        actionText: 'Review',
        type: ErrorType.validation,
      );
    }

    if (error is CacheFailure || error is CacheException) {
      return createFailure(
        title: 'Something went wrong',
        userMessage: 'Saved information is unavailable. Try again.',
        actionText: 'Retry',
        type: ErrorType.unknown,
      );
    }

    if (error is ServerFailure) {
      return createFailure(
        title: 'Something went wrong',
        userMessage: 'Something went wrong. Try again.',
        actionText: 'Retry',
        type: ErrorType.server,
      );
    }

    if (error is UnexpectedFailure) {
      return createFailure(
        title: 'Something went wrong',
        userMessage: error.message,
        actionText: 'Retry',
        type: ErrorType.unknown,
      );
    }

    if (error is Failure) {
      return createFailure(userMessage: error.message, type: ErrorType.unknown);
    }

    return createFailure(
      title: 'Something went wrong',
      userMessage: 'Something went wrong. Try again.',
      actionText: 'Retry',
      type: ErrorType.unknown,
    );
  }

  static AppFailure? _fromDiagnostic(
    NetworkErrorCategory category,
    AppFailure Function({
      required ErrorType type,
      required String userMessage,
      String? title,
      String? actionText,
    })
    createFailure,
  ) {
    final mapped = mapDiagnosticCategoryToFailure(category);
    if (mapped == null) return null;
    if (mapped is NetworkFailure) {
      return _fromNetworkReason(mapped.reason, createFailure);
    }
    if (mapped case ServerFailure(:final statusCode?)) {
      return _fromStatusCode(statusCode, createFailure);
    }
    if (category == NetworkErrorCategory.invalidJson) {
      return createFailure(
        title: 'Something went wrong',
        userMessage: mapped.message,
        actionText: 'Retry',
        type: ErrorType.server,
      );
    }
    if (category == NetworkErrorCategory.invalidServerResponse) {
      return createFailure(
        title: 'Something went wrong',
        userMessage: mapped.message,
        actionText: 'Retry',
        type: ErrorType.server,
      );
    }
    if (category == NetworkErrorCategory.requestCancelled) {
      return createFailure(
        title: 'Something went wrong',
        userMessage: mapped.message,
        actionText: 'Retry',
        type: ErrorType.unknown,
      );
    }
    return null;
  }

  static AppFailure _fromNetworkReason(
    NetworkFailureReason reason,
    AppFailure Function({
      required ErrorType type,
      required String userMessage,
      String? title,
      String? actionText,
    })
    createFailure,
  ) {
    return switch (reason) {
      NetworkFailureReason.serverUnreachable => createFailure(
        title: 'Unable to connect',
        userMessage: 'Unable to connect. Try again.',
        actionText: 'Retry',
        type: ErrorType.network,
      ),
      NetworkFailureReason.offline => createFailure(
        title: 'No internet connection',
        userMessage: 'Check your internet and try again.',
        actionText: 'Retry',
        type: ErrorType.network,
      ),
      NetworkFailureReason.dnsLookup => createFailure(
        title: 'Unable to connect',
        userMessage: 'Unable to connect. Check your connection.',
        actionText: 'Retry',
        type: ErrorType.network,
      ),
      NetworkFailureReason.tlsHandshake => createFailure(
        title: 'Unable to connect',
        userMessage: 'Unable to connect. Check your connection.',
        actionText: 'Retry',
        type: ErrorType.network,
      ),
      NetworkFailureReason.connectionInterrupted => createFailure(
        title: 'Connection lost',
        userMessage: 'Connection lost. Try again.',
        actionText: 'Retry',
        type: ErrorType.network,
      ),
    };
  }

  static AppFailure _fromStatusCode(
    int statusCode,
    AppFailure Function({
      required ErrorType type,
      required String userMessage,
      String? title,
      String? actionText,
    })
    createFailure,
  ) {
    final description = describeHttpStatusFailure(statusCode);
    return createFailure(
      title: description.title,
      userMessage: description.userMessage,
      actionText: description.actionText,
      type: description.type,
    );
  }

  static int? _statusCodeFor(Object error) {
    if (error is DioException) return error.response?.statusCode;
    if (error is ServerException) {
      return error.statusCode == 0 ? null : error.statusCode;
    }
    if (error is ServerFailure) return error.statusCode;
    return null;
  }

  static void _logTechnicalError(
    Object error,
    NetworkErrorDiagnostic diagnostic,
    StackTrace? stackTrace,
  ) {
    final safeError = error is DioException
        ? HttpLogFormatter.error(error)
        : error;
    developer.log(
      'Client error mapped to a safe user message: '
      'category=${diagnostic.label}.',
      name: 'shared-error-handler',
      error: safeError,
      stackTrace: stackTrace,
    );
  }
}

@immutable
abstract class Failure implements Exception {
  const Failure(this.message);

  final String message;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other.runtimeType == runtimeType &&
          other is Failure &&
          other.message == message;

  @override
  int get hashCode => Object.hash(runtimeType, message);

  @override
  String toString() => '$runtimeType: $message';
}

class BusinessRuleFailure extends Failure {
  const BusinessRuleFailure(super.message);
}

class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'Check your internet and try again.',
    this.reason = NetworkFailureReason.offline,
  ]);

  const NetworkFailure.serverUnreachable([
    super.message = 'Unable to connect. Try again.',
  ]) : reason = NetworkFailureReason.serverUnreachable;

  const NetworkFailure.offline([
    super.message = 'Check your internet and try again.',
  ]) : reason = NetworkFailureReason.offline;

  const NetworkFailure.dnsLookup([
    super.message = 'Unable to connect. Check your connection.',
  ]) : reason = NetworkFailureReason.dnsLookup;

  const NetworkFailure.tlsHandshake([
    super.message = 'Unable to connect. Check your connection.',
  ]) : reason = NetworkFailureReason.tlsHandshake;

  const NetworkFailure.connectionInterrupted([
    super.message = 'Connection lost. Try again.',
  ]) : reason = NetworkFailureReason.connectionInterrupted;

  final NetworkFailureReason reason;

  @override
  bool operator ==(Object other) =>
      super == other && other is NetworkFailure && other.reason == reason;

  @override
  int get hashCode => Object.hash(super.hashCode, reason);
}

class ValidationFailure extends Failure {
  const ValidationFailure([
    super.message = 'Check your details and try again.',
  ]);
}

class CacheFailure extends Failure {
  const CacheFailure([
    super.message = 'Saved information is unavailable. Try again.',
  ]);
}

class ServerFailure extends Failure {
  const ServerFailure([
    super.message = 'Something went wrong. Try again.',
    this.statusCode,
  ]);

  const factory ServerFailure.withStatusCode(String message, int statusCode) =
      ServerFailure._withStatusCode;

  const ServerFailure._withStatusCode(String message, int statusCode)
    : this(message, statusCode);

  final int? statusCode;

  @override
  bool operator ==(Object other) =>
      super == other &&
      other is ServerFailure &&
      other.statusCode == statusCode;

  @override
  int get hashCode => Object.hash(super.hashCode, statusCode);
}

class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message = 'Something went wrong. Try again.']);
}

({String title, String userMessage, String? actionText, ErrorType type})
describeHttpStatusFailure(int statusCode) => switch (statusCode) {
  401 => (
    title: 'Session expired',
    userMessage: 'Your session has expired. Sign in again.',
    actionText: 'Sign in',
    type: ErrorType.unauthorized,
  ),
  403 => (
    title: 'Not available',
    userMessage: 'This is not available for your account.',
    actionText: 'Go back',
    type: ErrorType.unauthorized,
  ),
  400 || 422 => (
    title: 'Check your details',
    userMessage: 'Check your details and try again.',
    actionText: 'Review',
    type: ErrorType.validation,
  ),
  404 => (
    title: 'Not found',
    userMessage: 'This is no longer available.',
    actionText: 'Retry',
    type: ErrorType.server,
  ),
  408 => (
    title: 'Taking too long',
    userMessage: 'This is taking too long. Try again.',
    actionText: 'Retry',
    type: ErrorType.server,
  ),
  409 => (
    title: 'Information changed',
    userMessage: 'This was updated. Refresh and try again.',
    actionText: 'Refresh',
    type: ErrorType.validation,
  ),
  429 => (
    title: 'Too many attempts',
    userMessage: 'Too many attempts. Wait a moment and try again.',
    actionText: null,
    type: ErrorType.server,
  ),
  502 => (
    title: 'Something went wrong',
    userMessage: 'Something went wrong. Try again in a moment.',
    actionText: 'Retry',
    type: ErrorType.server,
  ),
  503 => (
    title: 'Something went wrong',
    userMessage: 'Something went wrong. Try again in a moment.',
    actionText: 'Retry',
    type: ErrorType.server,
  ),
  504 => (
    title: 'Taking too long',
    userMessage: 'This is taking too long. Try again.',
    actionText: 'Retry',
    type: ErrorType.server,
  ),
  >= 500 => (
    title: 'Something went wrong',
    userMessage: 'Something went wrong. Try again.',
    actionText: 'Retry',
    type: ErrorType.server,
  ),
  _ => (
    title: 'Something went wrong',
    userMessage: 'Unable to complete that. Try again.',
    actionText: 'Retry',
    type: ErrorType.unknown,
  ),
};

Failure? mapDiagnosticCategoryToFailure(
  NetworkErrorCategory category, {
  String? offlineMessage,
  String timeoutMessage = 'This is taking too long. Try again.',
}) {
  return switch (category) {
    NetworkErrorCategory.connectionRefused ||
    NetworkErrorCategory.hostUnreachable =>
      const NetworkFailure.serverUnreachable(),
    NetworkErrorCategory.deviceOffline => NetworkFailure.offline(
      offlineMessage ?? 'Check your internet and try again.',
    ),
    NetworkErrorCategory.dnsFailure => const NetworkFailure.dnsLookup(),
    NetworkErrorCategory.tlsFailure => const NetworkFailure.tlsHandshake(),
    NetworkErrorCategory.connectionError =>
      const NetworkFailure.connectionInterrupted(),
    NetworkErrorCategory.connectionTimeout ||
    NetworkErrorCategory.sendTimeout ||
    NetworkErrorCategory.receiveTimeout ||
    NetworkErrorCategory.requestTimeout => ServerFailure.withStatusCode(
      timeoutMessage,
      504,
    ),
    NetworkErrorCategory.requestCancelled => const UnexpectedFailure(
      'Something went wrong. Try again.',
    ),
    NetworkErrorCategory.invalidJson => const ServerFailure(
      'Something went wrong. Try again.',
    ),
    NetworkErrorCategory.invalidServerResponse => const ServerFailure(
      'Something went wrong. Try again.',
    ),
    _ => null,
  };
}
