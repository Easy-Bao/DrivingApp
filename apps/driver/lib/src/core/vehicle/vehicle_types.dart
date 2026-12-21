const driverVehicleTypes = <String>['Bao Bao', 'Tricycle'];

String? matchDriverVehicleType(String value) {
  final key = _letters(value);
  if (key.isEmpty) return null;
  for (final type in driverVehicleTypes) {
    if (_letters(type) == key) return type;
  }
  return null;
}

bool isValidPlateNumber(String value) {
  final normalized = value.trim();
  return RegExp(r'^[A-Za-z0-9 -]+$').hasMatch(normalized) &&
      RegExp('[0-9]').hasMatch(normalized) &&
      RegExp('[A-Za-z0-9]').allMatches(normalized).length >= 3;
}

String _letters(String value) =>
    value.toLowerCase().replaceAll(RegExp('[^a-z]'), '');
