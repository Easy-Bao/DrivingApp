final _phMobilePattern = RegExp(r'^(\+639|639|09)\d{9}$');

bool isValidPhMobileNumber(String phone) =>
    _phMobilePattern.hasMatch(phone.replaceAll(RegExp(r'[^0-9+]'), ''));

String normalizePhMobileNumber(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('63')) return '+$digits';
  if (digits.startsWith('0')) return '+63${digits.substring(1)}';
  return '+63$digits';
}
