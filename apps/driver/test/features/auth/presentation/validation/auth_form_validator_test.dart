import 'package:driver/src/features/auth/domain/validators/phone_number_validator.dart';
import 'package:driver/src/features/auth/presentation/validation/auth_form_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('email asks for an address, then a valid one', () {
    expect(authFormValidator.email('  '), 'Enter your email address.');
    expect(
      authFormValidator.email('driver@invalid'),
      'Enter a valid email address.',
    );
    expect(authFormValidator.email(' driver@example.com '), isNull);
  });

  test('passwords need text to sign in and eight characters when new', () {
    expect(authFormValidator.currentPassword(''), 'Enter your password.');
    expect(authFormValidator.currentPassword('x'), isNull);
    expect(
      authFormValidator.newPassword('short'),
      'Use at least 8 characters.',
    );
    expect(authFormValidator.newPassword('long-enough'), isNull);
  });

  test('phone accepts local and international Philippine mobile numbers', () {
    expect(authFormValidator.phone(''), 'Enter your mobile number.');
    expect(
      authFormValidator.phone('12345'),
      'Enter a valid mobile number, like 09171234567.',
    );
    for (final number in ['09171234567', '+639171234567', '639171234567']) {
      expect(authFormValidator.phone(number), isNull, reason: number);
      expect(normalizePhMobileNumber(number), '+639171234567', reason: number);
    }
  });

  test('verification code must be six digits', () {
    expect(authFormValidator.verificationCode(' 123456 '), isNull);
    for (final code in ['12345', '12345a', '1234567']) {
      expect(
        authFormValidator.verificationCode(code),
        'Enter the 6-digit verification code.',
        reason: code,
      );
    }
  });

  test('vehicle details are required', () {
    expect(authFormValidator.vehicleType(' '), 'Choose your vehicle type.');
    expect(authFormValidator.vehicleType('Sedan'), 'Choose your vehicle type.');
    expect(authFormValidator.vehicleType('Bao Bao'), isNull);
    expect(authFormValidator.vehicleType('tricycle'), isNull);
    expect(authFormValidator.plateNumber(''), 'Enter your plate number.');
    for (final plate in ['ABC 123', 'ABCD 1234', 'abc 123']) {
      expect(authFormValidator.plateNumber(plate), isNull, reason: plate);
    }
    for (final plate in [
      'NOPLATE',
      'ABC 1234',
      'ABCD 123',
      '123 ABC',
      'ABC123',
    ]) {
      expect(
        authFormValidator.plateNumber(plate),
        'Use the format ABC 123 or ABCD 1234.',
        reason: plate,
      );
    }
  });

  test('names need a first name, a middle initial and a last name', () {
    for (final name in [
      'Xyel D. Tenefrancia',
      'Juan  D.  Dela Cruz Jr.',
      'Ma. Niña S. O’Brien-Reyes',
    ]) {
      expect(authFormValidator.name(name), isNull, reason: name);
    }
    expect(authFormValidator.name('  '), 'Enter your full name.');
    for (final name in [
      'Juan',
      'Juan Cruz',
      'Juan D.',
      'Juan D Cruz',
      'Juan Dela Cruz',
      'J. D. Cruz',
      'Juan 2 D. Cruz',
      '<b>Juan</b> D. Cruz',
    ]) {
      expect(
        authFormValidator.name(name),
        'Use your first name, middle initial and last name, like Juan D. Cruz.',
        reason: name,
      );
    }
  });

  test('new passwords cannot be easy to guess', () {
    expect(
      authFormValidator.newPassword('juancruz1', personal: ['Juan Cruz']),
      'This password is easy to guess. Try a longer phrase.',
    );
  });
}
