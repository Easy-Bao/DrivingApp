import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

final class _Adapter(this._respond) implements HttpClientAdapter {
  final ResponseBody Function(RequestOptions options) _respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return _respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object? body) => ResponseBody.fromString(
  body == null ? '' : jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

(AccountSecurityClient, _Adapter) _client(
  ResponseBody Function(RequestOptions options) respond,
) {
  final adapter = _Adapter(respond);
  final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'))
    ..httpClientAdapter = adapter;
  return (AccountSecurityClient(dio), adapter);
}

void main() {
  test(
    'change password sends both passwords and returns the new session',
    () async {
      final (client, adapter) = _client(
        (_) => _json(200, {
          'success': true,
          'data': {'token': 'access', 'refreshToken': 'refresh'},
        }),
      );

      final session = await client.changePassword(
        currentPassword: 'old-pass1',
        newPassword: 'new-pass12',
      );

      expect(session.token, 'access');
      expect(session.refreshToken, 'refresh');
      expect(adapter.requests.single.method, 'PATCH');
      expect(
        adapter.requests.single.path,
        AccountSecurityClient.changePasswordPath,
      );
      expect(adapter.requests.single.data, {
        'current_password': 'old-pass1',
        'new_password': 'new-pass12',
      });
    },
  );

  test('change password explains a wrong current password', () async {
    final (client, _) = _client((_) => _json(422, {'message': 'x'}));

    expect(
      () => client.changePassword(currentPassword: 'a', newPassword: 'b'),
      throwsA(
        isA<AccountSecurityException>().having(
          (error) => error.message,
          'message',
          'Your current password is incorrect.',
        ),
      ),
    );
  });

  test('delete account sends the password with a delete request', () async {
    final (client, adapter) = _client((_) => _json(204, null));

    await client.deleteAccount(password: 'secret-pw');

    expect(adapter.requests.single.method, 'DELETE');
    expect(adapter.requests.single.path, AccountSecurityClient.accountPath);
    expect(adapter.requests.single.data, {'current_password': 'secret-pw'});
  });

  test('delete account says what blocks it', () async {
    Future<String> messageFor(int status, Object? body) async {
      final (client, _) = _client((_) => _json(status, body));
      try {
        await client.deleteAccount(password: 'secret-pw');
      } on AccountSecurityException catch (error) {
        return error.message;
      }
      fail('expected a failure');
    }

    expect(await messageFor(422, null), 'Your password is incorrect.');
    expect(
      await messageFor(409, {'message': 'Settle your wallet balance first.'}),
      'Settle your wallet balance first.',
    );
    expect(
      await messageFor(409, {'message': 'Finish or cancel first.'}),
      'Finish or cancel your current ride or request first.',
    );
  });
}
