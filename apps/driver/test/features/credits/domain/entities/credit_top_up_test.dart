import 'package:driver/src/features/credits/data/repositories/credits_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';

void main() {
  const json = <String, dynamic>{
    'bank_name': 'BDO',
    'account_name': 'Drive Ops',
    'account_number': '0012 3456',
    'credit_base_price_amount': 70,
    'commission_bps': 2000,
  };

  test('100 credits cost 70 pesos plus 20 percent commission', () {
    final details = parsePaymentDetails(json);

    expect(details.basePriceFor(100), 7000);
    expect(details.commissionFor(100), 1400);
    expect(details.totalPriceFor(100), 8400);
    expect(details.commissionPercentLabel, '20%');
  });

  test('payment details without a credit price are refused', () {
    expect(
      () => parsePaymentDetails({...json, 'credit_base_price_amount': 0}),
      throwsA(isA<DataParsingException>()),
    );
    expect(
      () => parsePaymentDetails({...json}..remove('commission_bps')),
      throwsA(isA<DataParsingException>()),
    );
  });
}
