import 'dart:async';
import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:driver/src/features/credits/domain/repositories/credits_repository.dart';
import 'package:driver/src/features/credits/presentation/bloc/top_up_cubit.dart';
import 'package:driver/src/features/credits/presentation/pages/top_up_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockCreditsRepository extends Mock implements CreditsRepository {}

final _png = base64PngPixel();

Uint8List base64PngPixel() => Uint8List.fromList(const [
  0x89,
  0x50,
  0x4e,
  0x47,
  0x0d,
  0x0a,
  0x1a,
  0x0a,
  0x00,
  0x00,
  0x00,
  0x0d,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1f,
  0x15,
  0xc4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0d,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9c,
  0x63,
  0xf8,
  0xff,
  0xff,
  0x3f,
  0x00,
  0x05,
  0xfe,
  0x02,
  0xfe,
  0xa7,
  0x35,
  0x81,
  0x84,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4e,
  0x44,
  0xae,
  0x42,
  0x60,
  0x82,
]);

void main() {
  setUpAll(() => registerFallbackValue(Uint8List(0)));

  testWidgets('guides driver through amount, payment, and proof stages', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _MockCreditsRepository();
    when(repository.fetchPaymentDetails).thenAnswer(
      (_) async => const Ok(
        CreditPaymentDetails(
          bankName: 'BDO',
          accountName: 'Drive Ops',
          accountNumber: '0012 3456',
          creditPriceCentavos: 70,
          commissionBps: 2000,
        ),
      ),
    );
    when(repository.fetchPaymentQRCode).thenAnswer((_) async => Ok(_png));
    when(
      () => repository.requestTopUp(
        amount: 200,
        payerReference: '',
        proof: any(named: 'proof'),
        proofContentType: 'image/png',
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer(
      (_) async => Ok(
        CreditTopUp(
          id: 4,
          reference: 'TU-ABCD2345',
          amount: 200,
          priceCentavos: 16800,
          status: CreditTopUpStatus.pending,
          createdAt: DateTime.utc(2026, 12, 16),
        ),
      ),
    );
    bool? closedWith;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider<TopUpCubit>(
          create: (_) {
            final cubit = TopUpCubit(repository: repository);
            unawaited(cubit.load());
            return cubit;
          },
          child: TopUpPage(
            pickProof: () async => _png,
            onClose: (submitted) => closedWith = submitted,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('driver-top-up-step-progress')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('driver-top-up-stage-amount')),
      findsOneWidget,
    );
    expect(find.text('Step 1 of 3 · Amount'), findsOneWidget);

    for (final step in ['payment', 'proof']) {
      await tester.tap(
        find.byKey(ValueKey<String>('driver-top-up-step-$step')),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(find.text('Step 1 of 3 · Amount'), findsOneWidget);
    }
    final amounts = [
      for (final amount in ['50', '100', '200'])
        tester.getRect(
          find.byKey(ValueKey<String>('driver-top-up-amount-$amount')),
        ),
    ];
    expect(amounts.map((rect) => rect.top).toSet(), hasLength(1));
    expect(amounts.map((rect) => rect.width.round()).toSet(), hasLength(1));

    await tester.tap(
      find.byKey(const ValueKey<String>('driver-top-up-amount-200')),
    );
    await tester.pumpAndSettle();
    expect(find.text('₱140.00 + ₱28.00 commission (20%)'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('driver-top-up-next')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('driver-top-up-stage-payment')),
      findsOneWidget,
    );
    expect(find.text('Step 2 of 3 · Payment'), findsOneWidget);
    expect(find.text('Transfer exactly ₱168.00'), findsOneWidget);
    expect(find.text('BDO'), findsOneWidget);
    expect(find.text('Drive Ops'), findsOneWidget);
    expect(find.text('0012 3456'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('driver-top-up-qr')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey<String>('driver-top-up-next')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('driver-top-up-stage-proof')),
      findsOneWidget,
    );
    expect(find.text('Step 3 of 3 · Proof'), findsOneWidget);
    expect(find.text('Add your payment screenshot to submit'), findsOneWidget);

    final submit = find.byKey(const ValueKey<String>('driver-top-up-submit'));
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);

    await tester.tap(
      find.byKey(const ValueKey<String>('driver-top-up-add-proof')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('driver-top-up-proof')),
      findsOneWidget,
    );
    expect(find.text('Screenshot attached'), findsOneWidget);
    expect(find.text('Ready'), findsOneWidget);

    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.text('Top up sent'), findsOneWidget);
    expect(find.text('TU-ABCD2345'), findsOneWidget);
    expect(find.text('Under review'), findsOneWidget);
    await tester.tap(find.text('Done'));
    expect(closedWith, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'supports custom amount, stage back navigation, QR retry, and completion back press',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = _MockCreditsRepository();
      when(repository.fetchPaymentDetails).thenAnswer(
        (_) async => const Ok(
          CreditPaymentDetails(
            bankName: 'BDO',
            accountName: 'Drive Ops',
            accountNumber: '0012 3456',
            creditPriceCentavos: 70,
            commissionBps: 2000,
          ),
        ),
      );
      when(repository.fetchPaymentQRCode)
          .thenAnswer((_) async => const Err(ServerFailure('QR unavailable')));
      when(
        () => repository.requestTopUp(
          amount: 350,
          payerReference: '',
          proof: any(named: 'proof'),
          proofContentType: 'image/png',
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer(
        (_) async => Ok(
          CreditTopUp(
            id: 5,
            reference: 'TU-CUSTOM35',
            amount: 350,
            priceCentavos: 29400,
            status: CreditTopUpStatus.pending,
            createdAt: DateTime.utc(2026, 12, 16),
          ),
        ),
      );
      bool? closedWith;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: BlocProvider<TopUpCubit>(
            create: (_) {
              final cubit = TopUpCubit(repository: repository);
              unawaited(cubit.load());
              return cubit;
            },
            child: TopUpPage(
              pickProof: () async => _png,
              onClose: (submitted) => closedWith = submitted,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('driver-top-up-amount-other')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey<String>('driver-top-up-custom-amount')),
        '25',
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey<String>('driver-top-up-next')),
            )
            .onPressed,
        isNull,
      );

      await tester.enterText(
        find.byKey(const ValueKey<String>('driver-top-up-custom-amount')),
        '350',
      );
      await tester.pumpAndSettle();
      expect(find.text('₱245.00 + ₱49.00 commission (20%)'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('driver-top-up-next')),
      );
      await tester.pumpAndSettle();
      expect(find.text('BDO'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('driver-top-up-qr-retry')),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(closedWith, isNull);
      expect(
        find.byKey(const ValueKey<String>('driver-top-up-stage-amount')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('driver-top-up-next')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('driver-top-up-next')),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('driver-top-up-add-proof')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('driver-top-up-submit')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Top up sent'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(closedWith, isTrue);
    },
  );

  testWidgets('renders all stages cleanly without overflow on narrow screens', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _MockCreditsRepository();
    when(repository.fetchPaymentDetails).thenAnswer(
      (_) async => const Ok(
        CreditPaymentDetails(
          bankName: 'Bank of the Philippine Islands',
          accountName: 'RideCo Mobility Operations Inc.',
          accountNumber: '0012 3456 7890',
          creditPriceCentavos: 70,
          commissionBps: 2000,
        ),
      ),
    );
    when(repository.fetchPaymentQRCode).thenAnswer((_) async => Ok(_png));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider<TopUpCubit>(
          create: (_) {
            final cubit = TopUpCubit(repository: repository);
            unawaited(cubit.load());
            return cubit;
          },
          child: TopUpPage(pickProof: () async => _png, onClose: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Continue to payment'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey<String>('driver-top-up-next')));
    await tester.pumpAndSettle();
    expect(find.text('Pay with your bank app'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey<String>('driver-top-up-next')));
    await tester.pumpAndSettle();
    expect(find.text('Upload proof of payment'), findsOneWidget);
    expect(find.text('Payment'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
