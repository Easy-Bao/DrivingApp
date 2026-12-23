const _minimumPersonalLength = 4;

const _keyboardRuns = <String>[
  '01234567890',
  '09876543210',
  'abcdefghijklmnopqrstuvwxyz',
  'qwertyuiop',
  'asdfghjkl',
  'zxcvbnm',
  '1q2w3e4r5t6y7u8i9o0p',
];

const _commonWords = <String>{
  'password', 'passw0rd', 'p@ssword', 'p@ssw0rd', 'pass', 'mypassword', //
  'admin', 'administrator', 'welcome', 'letmein', 'login', 'changeme',
  'iloveyou', 'ilove', 'loveyou', 'mahalkita', 'mahalko', 'princess',
  'sunshine', 'football', 'baseball', 'basketball', 'superman', 'batman',
  'pokemon', 'dragon', 'monkey', 'master', 'shadow', 'michael', 'jordan',
  'charlie', 'computer', 'internet', 'samsung', 'google', 'facebook',
  'trustno', 'philippines', 'pilipinas', 'pinoy', 'qwerty', 'qwertyuiop',
  'qwe',
  'abc',
  'asd',
  'zxc',
  'easyride',
  'rideco',
  'driver',
  'passenger',
  'tricycle',
  'baobao',
};

final _outerSymbols = RegExp(r'^[^\p{L}]+|[^\p{L}]+$', unicode: true);
final _trailingSymbols = RegExp(r'[^\p{L}@]+$', unicode: true);
final _separators = RegExp(r'[^\p{L}\p{Nd}]', unicode: true);
final _whitespace = RegExp(r'\s+');

bool isGuessablePassword(
  String password, {
  Iterable<String> personal = const <String>[],
}) {
  final normalized = password.trim().toLowerCase();
  if (normalized.isEmpty) return false;
  if (_isRepeated(normalized) ||
      _keyboardRuns.any((run) => run.contains(normalized))) {
    return true;
  }
  final word = normalized.replaceAll(_outerSymbols, '');
  if (_commonWords.contains(word) ||
      _commonWords.contains(normalized.replaceAll(_trailingSymbols, ''))) {
    return true;
  }
  final candidates = {_compact(normalized), _compact(word)};
  return personal.expand(_personalParts).any(candidates.contains);
}

bool _isRepeated(String value) {
  for (var size = 1; size <= 3 && size < value.length; size++) {
    final repeated = value.substring(0, size) * (value.length ~/ size + 1);
    if (repeated.startsWith(value)) return true;
  }
  return false;
}

Iterable<String> _personalParts(String value) {
  final normalized = value.trim().toLowerCase();
  final at = normalized.indexOf('@');
  final national = normalized.startsWith('+63')
      ? normalized.substring(3)
      : null;
  final words = normalized.split(_whitespace);
  return [
    ...words,
    normalized,
    words.where((word) => _compact(word).length > 1).join(),
    if (at >= 0) normalized.substring(0, at),
    if (national != null) ...[national, '0$national'],
  ].map(_compact).where((part) => part.length >= _minimumPersonalLength);
}

String _compact(String value) => value.replaceAll(_separators, '');
