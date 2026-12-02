import 'package:material_ui/material_ui.dart';

/// Resolves the name shown for a passenger.
///
/// The profile API falls back to the sign-in email when no name was set, so a
/// name that looks like an email is replaced by the session name, or left
/// empty for callers to show their own placeholder.
String resolveProfileName({
  required String name,
  required String email,
  String sessionName = '',
}) {
  final trimmedName = name.trim();
  final trimmedEmail = email.trim().toLowerCase();
  if (_isPersonName(trimmedName) && trimmedName.toLowerCase() != trimmedEmail) {
    return trimmedName;
  }
  final trimmedSessionName = sessionName.trim();
  return _isPersonName(trimmedSessionName) ? trimmedSessionName : '';
}

/// Up to two initials for an avatar placeholder, or `P` for no usable name.
String profileInitials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where(_isPersonName)
      .toList(growable: false);
  if (parts.isEmpty) return 'P';
  final first = parts.first.characters.first;
  if (parts.length == 1) return first.toUpperCase();
  return '$first${parts.last.characters.first}'.toUpperCase();
}

bool _isPersonName(String value) => value.isNotEmpty && !value.contains('@');

/// Formats a Philippine mobile number as `+63 917 000 0001`, returning other
/// values unchanged so unexpected formats still render.
String formatProfilePhone(String phone) {
  final trimmed = phone.trim();
  var digits = trimmed.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('63')) {
    digits = digits.substring(2);
  } else if (digits.startsWith('0')) {
    digits = digits.substring(1);
  }
  if (digits.length != 10) return trimmed;
  return '+63 ${digits.substring(0, 3)} ${digits.substring(3, 6)} '
      '${digits.substring(6)}';
}
