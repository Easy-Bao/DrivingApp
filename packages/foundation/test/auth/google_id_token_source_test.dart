import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

void main() {
  test('reads a profile request from a needs-profile answer', () {
    final request = GoogleProfileRequest.fromResponse({
      'success': true,
      'data': {
        'needsProfile': true,
        'email': ' rider@example.com ',
        'name': 'Ana Cruz',
      },
    });

    expect(request?.email, 'rider@example.com');
    expect(request?.name, 'Ana Cruz');
  });

  test('reads a profile request from an unwrapped answer', () {
    final request = GoogleProfileRequest.fromResponse({
      'needsProfile': true,
      'email': 'driver@example.com',
      'name': '',
    });

    expect(request?.email, 'driver@example.com');
    expect(request?.name, isEmpty);
  });

  test('ignores a signed-in answer', () {
    expect(
      GoogleProfileRequest.fromResponse({
        'success': true,
        'data': {'token': 'access', 'refreshToken': 'refresh'},
      }),
      isNull,
    );
    expect(GoogleProfileRequest.fromResponse({'data': 'oops'}), isNull);
  });
}
