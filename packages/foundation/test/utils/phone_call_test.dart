import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

void main() {
  test('keeps digits and a leading plus sign only', () {
    expect(
      phoneCallUri(' +63 (917) 555-0101 ').toString(),
      'tel:+639175550101',
    );
    expect(phoneCallUri('0917 555 0101').toString(), 'tel:09175550101');
  });

  test('returns null when no digits remain', () {
    expect(phoneCallUri(''), isNull);
    expect(phoneCallUri(' - '), isNull);
  });
}
