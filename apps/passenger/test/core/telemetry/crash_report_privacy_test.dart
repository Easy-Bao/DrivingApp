import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:sentry_dio/sentry_dio.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

class _RecordingTransport implements Transport {
  final sent = StringBuffer();

  @override
  Future<SentryId?> send(SentryEnvelope envelope) async {
    for (final item in envelope.items) {
      sent.writeln(utf8.decode(await item.dataFactory(), allowMalformed: true));
    }
    return envelope.header.eventId;
  }
}

class _FailingAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString('{}', 500);

  @override
  void close({bool force = false}) {}
}

Future<String> _reportFailedSearch({required bool isPrivate}) async {
  final transport = _RecordingTransport();
  await Sentry.init((options) {
    options
      ..dsn = 'https://public@sentry.example.com/1'
      ..tracesSampleRate = 1
      ..transport = transport;
    if (isPrivate) hideRequestDetails(options);
  });
  final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
    ..httpClientAdapter = _FailingAdapter()
    ..addSentry();

  await Sentry.startSpan('search', (_) async {
    await expectLater(
      dio.get<void>(
        '/api/v1/places',
        queryParameters: {'query': 'clinic', 'lat': 7.8256, 'lng': 123.4596},
      ),
      throwsA(isA<DioException>()),
    );
  });
  await Sentry.captureMessage('after the search');
  await Sentry.close();
  return transport.sent.toString();
}

void main() {
  test('crash reports leave out coordinates and search text', () async {
    final plain = await _reportFailedSearch(isPrivate: false);
    expect(plain, contains('7.8256'));
    expect(plain, contains('http.query'));

    final report = await _reportFailedSearch(isPrivate: true);
    expect(report, contains('/api/v1/places'));
    expect(report, contains('http.client'));
    expect(report, contains('after the search'));
    expect(report, isNot(contains('7.8256')));
    expect(report, isNot(contains('123.4596')));
    expect(report, isNot(contains('clinic')));
  });
}
