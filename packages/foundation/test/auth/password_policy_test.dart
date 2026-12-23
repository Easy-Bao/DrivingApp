import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

void main() {
  const personal = [
    'juan.cruz@example.test',
    'Juan Dela Cruz',
    '+639171234567',
  ];

  test('refuses a name typed without its middle initial', () {
    expect(
      isGuessablePassword('juancruz1', personal: ['Juan D. Cruz']),
      isTrue,
    );
  });

  test('refuses common, patterned and personal passwords', () {
    for (final password in const [
      'password', 'Password123', 'P@ssw0rd!', '12345678', '87654321', //
      'aaaaaaaa', 'abababab', 'qwertyuiop', 'qwerty123', 'iloveyou2026',
      'mahalkita1',
      '1q2w3e4r',
      'abcdefgh',
      'easyride1',
      'rideco2026',
      '123driver123',
      'juan.cruz', 'JuanCruz1', 'juandelacruz', '09171234567', '9171234567',
      '+639171234567',
    ]) {
      expect(
        isGuessablePassword(password, personal: personal),
        isTrue,
        reason: password,
      );
    }
  });

  test('accepts passwords that only mention a common word', () {
    for (final password in const [
      'correct-horse', 'secret-8', 'Tubig&Apoy47', 'juan-loves-mangga', //
      'blue river stone', 'kX9!vq2L',
    ]) {
      expect(
        isGuessablePassword(password, personal: personal),
        isFalse,
        reason: password,
      );
    }
  });
}
