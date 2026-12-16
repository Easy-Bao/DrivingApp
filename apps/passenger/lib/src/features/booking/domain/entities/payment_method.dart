enum PaymentMethod {
  cash('cash');

  const PaymentMethod(this.wireValue);

  final String wireValue;

  String get label => switch (this) {
    PaymentMethod.cash => 'Cash',
  };

  String get payInstruction => switch (this) {
    PaymentMethod.cash => 'Pay your driver in cash',
  };

  static PaymentMethod fromWire(Object? value) {
    final normalized = value is String ? value.trim().toLowerCase() : '';
    for (final method in values) {
      if (method.wireValue == normalized) return method;
    }
    return PaymentMethod.cash;
  }
}
