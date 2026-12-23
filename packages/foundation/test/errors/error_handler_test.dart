import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

void main() {
  test('does not expose server failure details to the user', () {
    final message = ErrorHandler.getErrorMessage(
      const ServerFailure('database password leaked by the server'),
    );

    expect(message, 'Something went wrong. Try again.');
    expect(message, isNot(contains('database')));
  });

  test('keeps the missing configuration key out of the message', () {
    const error = ConfigurationException('API_BASE_URL is required.');
    final failure = ErrorHandler.getAppFailure(error);

    expect(failure.title, 'Unable to open the app');
    expect(failure.userMessage, 'Update the app or try again later.');
    expect(failure.technicalLog, same(error));
    expect(failure.type, ErrorType.configuration);
  });

  test('maps response parsing errors to an explicit format message', () {
    final failure = ErrorHandler.getAppFailure(
      const DataParsingException(message: 'missing field driver_id'),
    );

    expect(failure.title, 'Something went wrong');
    expect(failure.userMessage, 'Something went wrong. Try again.');
    expect(failure.userMessage, isNot(contains('driver_id')));
  });

  test('maps infrastructure failures to safe user-facing messages', () {
    expect(
      ErrorHandler.getErrorMessage(
        const CacheFailure('sqlite table passenger_saved_places is missing'),
      ),
      'Saved information is unavailable. Try again.',
    );
    expect(
      ErrorHandler.getErrorMessage(
        const NetworkFailure('SocketException: connection refused'),
      ),
      'Check your internet and try again.',
    );
  });

  test('shows the reason the app gave for a refused request', () {
    expect(
      ErrorHandler.getErrorMessage(
        const ValidationFailure('Choose a profile photo under 2 MB.'),
      ),
      'Choose a profile photo under 2 MB.',
    );
    expect(
      ErrorHandler.getErrorMessage(const ValidationFailure()),
      'Check your details and try again.',
    );
  });

  test('keeps the server reason out of a refused request', () {
    final failure = FailureMapper.fromException(
      const ServerException(
        message: 'unexpected field passenger_internal_id',
        statusCode: 422,
      ),
    );

    final message = ErrorHandler.getErrorMessage(failure);

    expect(message, 'Check your details and try again.');
    expect(message, isNot(contains('passenger_internal_id')));
  });

  test('maps HTTP statuses to the official safe message dictionary', () {
    final expectedMessages = <int, String>{
      401: 'Your session has expired. Sign in again.',
      403: 'This is not available for your account.',
      400: 'Check your details and try again.',
      422: 'Check your details and try again.',
      404: 'This is no longer available.',
      408: 'This is taking too long. Try again.',
      409: 'This was updated. Refresh and try again.',
      429: 'Too many attempts. Wait a moment and try again.',
      502: 'Something went wrong. Try again in a moment.',
      503: 'Something went wrong. Try again in a moment.',
      504: 'This is taking too long. Try again.',
      500: 'Something went wrong. Try again.',
    };

    for (final entry in expectedMessages.entries) {
      final message = ErrorHandler.getErrorMessage(
        _dioExceptionWithStatus(entry.key, 'pq: relation does not exist'),
      );

      expect(message, entry.value);
      expect(message, isNot(contains('pq')));
      expect(message, isNot(contains(entry.key.toString())));
    }
  });

  test('never uses technical words for any HTTP status', () {
    final technicalWords = RegExp(
      r'server|service|request|backend|invalid|time[d ]*out|\d',
      caseSensitive: false,
    );

    for (var status = 400; status < 600; status++) {
      final failure = ErrorHandler.getAppFailure(
        _dioExceptionWithStatus(status, 'pq: relation does not exist'),
      );

      expect(failure.title, isNot(matches(technicalWords)));
      expect(failure.userMessage, isNot(matches(technicalWords)));
    }
  });

  test('keeps title, CTA, type, and technical details separate', () {
    final technicalError = const ServerException(
      statusCode: 503,
      message: 'database relation passenger_profiles is missing',
    );

    final failure = ErrorHandler.getAppFailure(technicalError);

    expect(failure.title, 'Something went wrong');
    expect(failure.userMessage, 'Something went wrong. Try again in a moment.');
    expect(failure.actionText, 'Retry');
    expect(failure.type, ErrorType.server);
    expect(failure.technicalLog, same(technicalError));
    expect(failure.userMessage, isNot(contains('database')));
  });

  test(
    'maps connection, TLS, cancellation, and timeout failures specifically',
    () {
      expect(
        ErrorHandler.getErrorMessage(
          const SocketException(
            'Connection refused',
            osError: OSError('Connection refused', 111),
          ),
        ),
        'Unable to connect. Try again.',
      );
      expect(
        ErrorHandler.getErrorMessage(
          const NetworkCircuitOpenException(
            category: NetworkErrorCategory.connectionRefused,
          ),
        ),
        'Unable to connect. Try again.',
      );
      expect(
        ErrorHandler.getErrorMessage(
          const SocketException(
            'Network is unreachable',
            osError: OSError('Network is unreachable', 101),
          ),
        ),
        'Check your internet and try again.',
      );
      expect(
        ErrorHandler.getErrorMessage(const HandshakeException('tls failed')),
        'Unable to connect. Check your connection.',
      );
      expect(
        ErrorHandler.getErrorMessage(
          DioException(
            requestOptions: RequestOptions(path: '/test'),
            type: DioExceptionType.cancel,
          ),
        ),
        'Something went wrong. Try again.',
      );
      expect(
        ErrorHandler.getErrorMessage(TimeoutException('internal timeout')),
        'This is taking too long. Try again.',
      );
      expect(
        ErrorHandler.getErrorMessage(
          const SocketException(
            'Connection refused',
            osError: OSError('Connection refused', 61),
          ),
        ),
        'Unable to connect. Try again.',
      );
    },
  );

  test('preserves BusinessRuleFailure messages and Failure equality', () {
    expect(
      ErrorHandler.getErrorMessage(
        const BusinessRuleFailure('Go offline before changing vehicle.'),
      ),
      'Go offline before changing vehicle.',
    );
    expect(
      const ServerFailure('A', 500),
      equals(const ServerFailure('A', 500)),
    );
    expect(
      const ServerFailure('A', 500),
      isNot(equals(const ServerFailure('A', 503))),
    );
  });
}

DioException _dioExceptionWithStatus(int statusCode, String responseBody) {
  final requestOptions = RequestOptions(path: '/test');
  return DioException(
    requestOptions: requestOptions,
    response: Response<dynamic>(
      requestOptions: requestOptions,
      statusCode: statusCode,
      data: responseBody,
    ),
  );
}
