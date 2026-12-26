import 'dart:typed_data';

import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:driver/src/features/credits/domain/repositories/credits_repository.dart';
import 'package:driver/src/features/credits/presentation/bloc/top_up_cubit.dart';
import 'package:driver/src/features/credits/presentation/bloc/top_up_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';

class _MockCreditsRepository extends Mock implements CreditsRepository {}

final _png = Uint8List.fromList([
  0x89,
  0x50,
  0x4e,
  0x47,
  0x0d,
  0x0a,
  0x1a,
  0x0a,
  0x00,
]);

const _details = CreditPaymentDetails(
  bankName: 'BDO',
  accountName: 'Drive Ops',
  accountNumber: '0012 3456',
  creditPriceCentavos: 70,
  commissionBps: 2000,
);

void main() {
  setUpAll(() => registerFallbackValue(Uint8List(0)));

  late _MockCreditsRepository repository;

  setUp(() {
    repository = _MockCreditsRepository();
    when(repository.fetchPaymentDetails)
        .thenAnswer((_) async => const Ok(_details));
    when(repository.fetchPaymentQRCode).thenAnswer((_) async => Ok(_png));
  });

  test('sends the chosen amount with the screenshot', () async {
    final created = CreditTopUp(
      id: 4,
      reference: 'TU-ABCD2345',
      amount: 200,
      priceCentavos: 16800,
      status: CreditTopUpStatus.pending,
      createdAt: DateTime.utc(2026, 12, 16),
    );
    when(
      () => repository.requestTopUp(
        amount: 200,
        payerReference: 'BDO-778',
        proof: any(named: 'proof'),
        proofContentType: 'image/png',
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => Ok(created));
    final cubit = TopUpCubit(repository: repository);
    addTearDown(cubit.close);

    await cubit.load();
    cubit.selectAmount(200);
    expect(cubit.state.canSubmit, isFalse);
    expect(cubit.attachProof(_png), isNull);
    expect(cubit.state.canSubmit, isTrue);
    await cubit.submit(payerReference: 'BDO-778');

    expect(cubit.state.details, _details);
    expect(cubit.state.created, created);
    expect(cubit.state.canSubmit, isFalse);
  });

  test('refuses screenshots that are not JPEG or PNG', () {
    final cubit = TopUpCubit(repository: repository);
    addTearDown(cubit.close);

    final error = cubit.attachProof(Uint8List.fromList([1, 2, 3, 4]));

    expect(error, 'Choose a JPEG or PNG screenshot.');
    expect(cubit.state.proof, isNull);
    expect(cubit.state.submitErrorMessage, error);
  });

  test('refuses screenshots larger than 5 MB', () {
    final cubit = TopUpCubit(repository: repository);
    addTearDown(cubit.close);

    final error = cubit.attachProof(Uint8List(TopUpCubit.maxProofBytes + 1));

    expect(error, 'This screenshot is larger than 5 MB. Choose a smaller one.');
    expect(cubit.state.proof, isNull);
  });

  test('keeps the form when a top up is refused', () async {
    const failure = BusinessRuleFailure(
      'Wait for your pending top ups to be reviewed.',
    );
    when(
      () => repository.requestTopUp(
        amount: any(named: 'amount'),
        payerReference: any(named: 'payerReference'),
        proof: any(named: 'proof'),
        proofContentType: any(named: 'proofContentType'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async => const Err(failure));
    final cubit = TopUpCubit(repository: repository);
    addTearDown(cubit.close);

    await cubit.load();
    cubit.attachProof(_png);
    await cubit.submit();

    expect(cubit.state.created, isNull);
    expect(cubit.state.proof, isNotNull);
    expect(
      cubit.state.submitErrorMessage,
      ErrorHandler.getErrorMessage(failure),
    );
  });

  test('retries the same top up with the same key', () async {
    final keys = <String>[];
    when(
      () => repository.requestTopUp(
        amount: any(named: 'amount'),
        payerReference: any(named: 'payerReference'),
        proof: any(named: 'proof'),
        proofContentType: any(named: 'proofContentType'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((invocation) async {
      keys.add(invocation.namedArguments[#idempotencyKey] as String);
      return const Err(NetworkFailure('Check your connection.'));
    });
    final cubit = TopUpCubit(repository: repository);
    addTearDown(cubit.close);
    await cubit.load();
    cubit.attachProof(_png);

    await cubit.submit(payerReference: 'BDO-778');
    await cubit.submit(payerReference: 'BDO-778');
    cubit.selectAmount(500);
    await cubit.submit(payerReference: 'BDO-778');

    expect(keys, hasLength(3));
    expect(keys[1], keys[0]);
    expect(keys[2], isNot(keys[0]));
  });

  test('shows why top ups cannot load', () async {
    const failure = BusinessRuleFailure(
      'Top ups are not available yet. Try again later.',
    );
    when(repository.fetchPaymentDetails)
        .thenAnswer((_) async => const Err(failure));
    final cubit = TopUpCubit(repository: repository);
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.details, isNull);
    expect(cubit.state.loadErrorMessage, ErrorHandler.getErrorMessage(failure));
  });

  test('shows bank details and retries QR code if only the QR fails', () async {
    const qrFailure = ServerFailure('Unable to load QR code.');
    var qrCalls = 0;
    when(repository.fetchPaymentQRCode).thenAnswer((_) async {
      qrCalls += 1;
      return qrCalls == 1 ? const Err(qrFailure) : Ok(_png);
    });
    final cubit = TopUpCubit(repository: repository);
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.details, _details);
    expect(cubit.state.loadErrorMessage, isNull);
    expect(cubit.state.qrCode, isNull);
    expect(
      cubit.state.qrCodeErrorMessage,
      ErrorHandler.getErrorMessage(qrFailure),
    );

    await cubit.retryQrCode();

    expect(cubit.state.qrCode, _png);
    expect(cubit.state.qrCodeErrorMessage, isNull);
  });

  test('validates custom amounts within 50 to 5,000 credits', () async {
    final cubit = TopUpCubit(repository: repository);
    addTearDown(cubit.close);
    await cubit.load();
    cubit.attachProof(_png);

    cubit.setCustomAmount('25');
    expect(cubit.state.canSubmit, isFalse);
    expect(
      cubit.state.amountErrorMessage,
      'Choose an amount from 50 to 5,000 credits.',
    );

    cubit.setCustomAmount('350');
    expect(cubit.state.amount, 350);
    expect(cubit.state.amountErrorMessage, isNull);
    expect(cubit.state.canSubmit, isTrue);
  });

  test('preserves attached proof when reporting a picker error', () {
    final cubit = TopUpCubit(repository: repository);
    addTearDown(cubit.close);

    cubit.attachProof(_png);
    cubit.reportProofError('This screenshot is larger than 5 MB.');

    expect(cubit.state.proof, _png);
    expect(
      cubit.state.submitErrorMessage,
      'This screenshot is larger than 5 MB.',
    );
  });

  test(
    'advances and steps back through amount, payment, and proof stages',
    () async {
      final cubit = TopUpCubit(repository: repository);
      addTearDown(cubit.close);
      await cubit.load();

      expect(cubit.state.step, TopUpStep.amount);
      expect(cubit.previousStep(), isFalse);

      cubit.setCustomAmount('10');
      cubit.nextStep();
      expect(cubit.state.step, TopUpStep.amount);

      cubit.setCustomAmount('250');
      cubit.nextStep();
      expect(cubit.state.step, TopUpStep.payment);

      cubit.nextStep();
      expect(cubit.state.step, TopUpStep.proof);

      expect(cubit.previousStep(), isTrue);
      expect(cubit.state.step, TopUpStep.payment);

      cubit.goToStep(TopUpStep.proof);
      expect(cubit.state.step, TopUpStep.payment);

      cubit.goToStep(TopUpStep.amount);
      expect(cubit.state.step, TopUpStep.amount);

      cubit.goToStep(TopUpStep.proof);
      expect(cubit.state.step, TopUpStep.amount);
    },
  );
}
