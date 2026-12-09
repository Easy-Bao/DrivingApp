enum FareDiscount {
  none(''),
  student('student'),
  senior('senior'),
  pwd('pwd');

  const FareDiscount(this.wireValue);

  final String wireValue;

  bool get applies => this != FareDiscount.none;

  String get label => switch (this) {
    FareDiscount.none => 'None',
    FareDiscount.student => 'Student',
    FareDiscount.senior => 'Senior',
    FareDiscount.pwd => 'PWD',
  };

  static FareDiscount fromWire(Object? value) {
    final normalized = value is String ? value.trim().toLowerCase() : '';
    for (final discount in values) {
      if (discount.wireValue == normalized) return discount;
    }
    return FareDiscount.none;
  }
}
