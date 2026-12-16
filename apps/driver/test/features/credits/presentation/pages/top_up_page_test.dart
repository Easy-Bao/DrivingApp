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

  testWidgets('shows the bank details and confirms the top up ID', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _MockCreditsRepository();
    when(repository.fetchPaymentDetails).thenAnswer(
      (_) async => const Ok(
        CreditPaymentDetails(
          bankName: 'BDO',
          accountName: 'Drive Ops',
          accountNumber: '0012 3456',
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
      ),
    ).thenAnswer(
      (_) async => Ok(
        CreditTopUp(
          id: 4,
          reference: 'TU-ABCD2345',
          amount: 200,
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

    expect(find.text('BDO'), findsOneWidget);
    expect(find.text('Drive Ops'), findsOneWidget);
    expect(find.text('0012 3456'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('driver-top-up-qr')),
      findsOneWidget,
    );

    final submit = find.byKey(const ValueKey<String>('driver-top-up-submit'));
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);

    await tester.tap(
      find.byKey(const ValueKey<String>('driver-top-up-amount-200')),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('for 200 credits'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('driver-top-up-add-proof')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('driver-top-up-proof')),
      findsOneWidget,
    );

    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.text('Top up sent'), findsOneWidget);
    expect(find.text('TU-ABCD2345'), findsOneWidget);
    await tester.tap(find.text('Done'));
    expect(closedWith, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('supports custom amount and refreshes on completion back press', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _MockCreditsRepository();
    when(repository.fetchPaymentDetails).thenAnswer(
      (_) async => const Ok(
        CreditPaymentDetails(
          bankName: 'BDO',
          accountName: 'Drive Ops',
          accountNumber: '0012 3456',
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
      ),
    ).thenAnswer(
      (_) async => Ok(
        CreditTopUp(
          id: 5,
          reference: 'TU-CUSTOM35',
          amount: 350,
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

    expect(find.text('BDO'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('driver-top-up-qr-retry')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('driver-top-up-amount-other')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey<String>('driver-top-up-custom-amount')),
      '350',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('for 350 credits'), findsOneWidget);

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
  });
}
