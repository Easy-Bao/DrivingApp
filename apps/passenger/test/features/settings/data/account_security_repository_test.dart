import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/settings/data/account_security_repository.dart';

class _MockSessionStore extends Mock implements SessionStore {}

final class _Adapter(this.status, this.body) implements HttpClientAdapter {
  final int status;
  final Object? body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    body == null ? '' : jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

AccountSecurityRepository _repository(
  SessionStore store,
  int status,
  Object? body,
) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
    ..httpClientAdapter = _Adapter(status, body);
  return AccountSecurityRepository(
    client: AccountSecurityClient(dio),
    sessionStore: store,
  );
}

void main() {
  late _MockSessionStore store;

  setUp(() {
    store = _MockSessionStore();
    when(() => store.saveToken(any())).thenAnswer((_) async {});
    when(() => store.saveRefreshToken(any())).thenAnswer((_) async {});
  });

  test('a password change keeps this device signed in', () async {
    final repository = _repository(store, 200, {
      'success': true,
      'data': {'token': 'new-access', 'refreshToken': 'new-refresh'},
    });

    final failure = await repository.changePassword(
      currentPassword: 'old-pass1',
      newPassword: 'new-pass12',
    );

    expect(failure, isNull);
    verify(() => store.saveToken('new-access')).called(1);
    verify(() => store.saveRefreshToken('new-refresh')).called(1);
  });

  test('a refused change keeps the stored session', () async {
    final repository = _repository(store, 422, {'message': 'x'});

    final failure = await repository.changePassword(
      currentPassword: 'wrong',
      newPassword: 'new-pass12',
    );

    expect(failure, 'Your current password is incorrect.');
    verifyNever(() => store.saveToken(any()));
  });

  test('deletion reports what blocks it', () async {
    final repository = _repository(store, 409, {'message': 'ride'});

    expect(
      await repository.deleteAccount(password: 'secret-pw'),
      'Finish or cancel your current ride or request first.',
    );
  });
}
