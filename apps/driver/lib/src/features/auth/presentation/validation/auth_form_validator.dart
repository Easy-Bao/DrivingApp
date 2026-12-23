import 'dart:convert';

import 'package:driver/src/core/vehicle/plate_number.dart';
import 'package:driver/src/core/vehicle/vehicle_types.dart';
import 'package:driver/src/features/auth/domain/validators/phone_number_validator.dart';
import 'package:foundation/foundation.dart';

final class const AuthFormValidator() {
  static const minimumPasswordLength = 8;
  static const maximumPasswordBytes = 72;
  static const maximumNameLength = 100;
  static const maximumEmailLength = 254;

  static final RegExp _emailPattern = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  /// Accepts one or more first names, a single middle initial with a period,
  /// and one or more last names.
  static final RegExp _fullNamePattern = RegExp(
    r"^(?:\p{L}[\p{L}\p{M}'’-]+\.? )+\p{L}\p{M}*\.(?: \p{L}[\p{L}\p{M}'’-]+\.?)+$",
    unicode: true,
  );
  static final RegExp _verificationCodePattern = RegExp(r'^\d{6}$');

  String? name(String value) {
    final normalized = value.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (normalized.isEmpty) return 'Enter your full name.';
    if (normalized.runes.length > maximumNameLength) {
      return 'Keep your name to $maximumNameLength characters or fewer.';
    }
    return _fullNamePattern.hasMatch(normalized)
        ? null
        : 'Use your first name, middle initial and last name, like Juan D. Cruz.';
  }

  String? email(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) return 'Enter your email address.';
    if (normalized.length > maximumEmailLength ||
        !_emailPattern.hasMatch(normalized)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? phone(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) return 'Enter your mobile number.';
    if (!isValidPhMobileNumber(normalized)) {
      return 'Enter a valid mobile number, like 09171234567.';
    }
    return null;
  }

  String? currentPassword(String value) =>
      value.isEmpty ? 'Enter your password.' : null;

  String? newPassword(
    String value, {
    Iterable<String> personal = const <String>[],
  }) {
    if (value.length < minimumPasswordLength) {
      return 'Use at least $minimumPasswordLength characters.';
    }
    if (utf8.encode(value).length > maximumPasswordBytes) {
      return 'Use $maximumPasswordBytes characters or fewer.';
    }
    if (isGuessablePassword(value, personal: personal)) {
      return 'This password is easy to guess. Try a longer phrase.';
    }
    return null;
  }

  String? vehicleType(String value) => matchDriverVehicleType(value) == null
      ? 'Choose your vehicle type.'
      : null;

  String? plateNumber(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) return 'Enter your plate number.';
    return isValidPlateNumber(normalized) ? null : plateNumberFormatMessage;
  }

  String? verificationCode(String value) =>
      _verificationCodePattern.hasMatch(value.trim())
      ? null
      : 'Enter the 6-digit verification code.';
}

const authFormValidator = AuthFormValidator();
