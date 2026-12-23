import 'package:flutter/services.dart';

const plateNumberFormatMessage = 'Use the format ABC 123 or ABCD 1234.';

const _maximumPlateLetters = 4;
const _maximumPlateDigits = 4;

final _platePattern = RegExp(r'^(?:[A-Z]{3} [0-9]{3}|[A-Z]{4} [0-9]{4})$');
final _plateLetter = RegExp('[A-Z]');
final _plateDigit = RegExp('[0-9]');

bool isValidPlateNumber(String value) =>
    _platePattern.hasMatch(value.trim().toUpperCase());

String formatPlateNumber(String value) {
  final letters = StringBuffer();
  final digits = StringBuffer();
  for (final character in value.toUpperCase().split('')) {
    if (_plateDigit.hasMatch(character)) {
      if (digits.length < _maximumPlateDigits) digits.write(character);
    } else if (_plateLetter.hasMatch(character) &&
        digits.isEmpty &&
        letters.length < _maximumPlateLetters) {
      letters.write(character);
    }
  }
  return [letters, digits].where((part) => part.isNotEmpty).join(' ');
}

final _plateInText = RegExp(
  r'(?<![A-Z0-9])(?:[A-Z]{3}[ .·-]*[0-9]{3}|[A-Z]{4}[ .·-]*[0-9]{4})(?![A-Z0-9])',
);

String? findPlateNumber(Iterable<String> lines) {
  final text = lines.map((line) => line.toUpperCase().trim()).join('\n');
  final match =
      _plateInText.firstMatch(text) ??
      _plateInText.firstMatch(text.replaceAll('\n', ' '));
  return match == null ? null : formatPlateNumber(match[0]!);
}

class const PlateNumberInputFormatter() extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final cursor = newValue.selection.end;
    final beforeCursor = cursor < 0
        ? newValue.text
        : newValue.text.substring(0, cursor);
    return TextEditingValue(
      text: formatPlateNumber(newValue.text),
      selection: TextSelection.collapsed(
        offset: formatPlateNumber(beforeCursor).length,
      ),
    );
  }
}
