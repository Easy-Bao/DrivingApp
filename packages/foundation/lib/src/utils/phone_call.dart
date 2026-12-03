/// Builds a dialer link for [phone], keeping only digits and one leading plus
/// sign so spaces, dashes or brackets never reach the phone app. Returns null
/// when no digits remain.
Uri? phoneCallUri(String phone) {
  final trimmed = phone.trim();
  final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;
  final prefix = trimmed.startsWith('+') ? '+' : '';
  return Uri(scheme: 'tel', path: '$prefix$digits');
}
