const driverVehicleTypes = <String>['Bao Bao', 'Tricycle'];

String? matchDriverVehicleType(String value) {
  final key = _letters(value);
  if (key.isEmpty) return null;
  for (final type in driverVehicleTypes) {
    if (_letters(type) == key) return type;
  }
  return null;
}

String _letters(String value) =>
    value.toLowerCase().replaceAll(RegExp('[^a-z]'), '');
