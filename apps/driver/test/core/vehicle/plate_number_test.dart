import 'package:driver/src/core/vehicle/plate_number.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TextEditingValue typed(String text, {int? cursor}) =>
      const PlateNumberInputFormatter().formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: cursor ?? text.length),
        ),
      );

  test('adds the space as the first digit is typed', () {
    var value = TextEditingValue.empty;
    final shown = <String>[];
    for (final character in 'abc123'.split('')) {
      value = typed('${value.text}$character');
      shown.add(value.text);
    }
    expect(shown, ['A', 'AB', 'ABC', 'ABC 1', 'ABC 12', 'ABC 123']);
    expect(value.selection.end, 7);
  });

  test('keeps only a four letter and four digit plate', () {
    for (final MapEntry(key: raw, value: expected) in const {
      'abcd-1234': 'ABCD 1234',
      'ABCDE12345': 'ABCD 1234',
      'abc 1x2!3': 'ABC 123',
      'ABC ': 'ABC',
    }.entries) {
      expect(typed(raw).text, expected, reason: raw);
    }
  });

  test('does not shorten a longer plate into a valid one', () {
    expect(typed('ABC 1234').text, 'ABC 1234');
    expect(isValidPlateNumber('ABC 1234'), isFalse);
  });

  test('keeps the digits and the cursor when a letter is corrected', () {
    final value = typed('AB 123', cursor: 2);
    expect(value.text, 'AB 123');
    expect(value.selection.end, 2);
  });
}
