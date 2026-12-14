import 'package:driver/src/core/vehicle/vehicle_types.dart';
import 'package:driver/src/features/auth/domain/validators/phone_number_validator.dart';

final class const AuthFormValidator() {
  static const minimumPasswordLength = 8;

  static final RegExp _emailPattern = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );
  static final RegExp _verificationCodePattern = RegExp(r'^\d{6}$');

  String? name(String value) =>
      value.trim().isEmpty ? 'Enter your full name.' : null;

  String? email(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) return 'Enter your email address.';
    if (!_emailPattern.hasMatch(normalized)) {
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

  String? newPassword(String value) => value.length < minimumPasswordLength
      ? 'Use at least $minimumPasswordLength characters.'
      : null;

  String? vehicleType(String value) => matchDriverVehicleType(value) == null
      ? 'Choose your vehicle type.'
      : null;

  String? plateNumber(String value) =>
      value.trim().isEmpty ? 'Enter your plate number.' : null;

  String? verificationCode(String value) =>
      _verificationCodePattern.hasMatch(value.trim())
      ? null
      : 'Enter the 6-digit verification code.';
}

const authFormValidator = AuthFormValidator();
