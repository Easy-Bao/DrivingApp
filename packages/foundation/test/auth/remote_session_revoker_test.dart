import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter({this.fail = false});

  final bool fail;
  final List<RequestOptions> requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (fail) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    return ResponseBody.fromString('', 204);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('posts the refresh token to the logout endpoint', () async {
    final adapter = _RecordingAdapter();
    final client = Dio()..httpClientAdapter = adapter;

    await RemoteSessionRevoker(client).revoke(' refresh-token ');

    expect(adapter.requests, hasLength(1));
    expect(adapter.requests.single.path, AuthEndpoints.logout);
    expect(adapter.requests.single.data, {'refreshToken': 'refresh-token'});
  });

  test('skips the call without a token and ignores failures', () async {
    final adapter = _RecordingAdapter(fail: true);
    final client = Dio()..httpClientAdapter = adapter;
    final revoker = RemoteSessionRevoker(client);

    await revoker.revoke(null);
    await revoker.revoke('  ');
    expect(adapter.requests, isEmpty);

    await expectLater(revoker.revoke('refresh-token'), completes);
    expect(adapter.requests, hasLength(1));
  });
}
