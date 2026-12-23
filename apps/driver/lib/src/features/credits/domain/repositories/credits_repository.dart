import 'dart:typed_data';

import 'package:driver/src/features/credits/domain/entities/credit_entry.dart';
import 'package:driver/src/features/credits/domain/entities/credit_summary.dart';
import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:foundation/foundation.dart';

abstract interface class CreditsRepository {
  Future<Result<CreditSummary, Failure>> fetchSummary();

  Future<Result<CreditEntryPage, Failure>> fetchEntries({int? before});

  Future<Result<List<CreditTopUp>, Failure>> fetchTopUps();

  Future<Result<CreditPaymentDetails, Failure>> fetchPaymentDetails();

  Future<Result<Uint8List, Failure>> fetchPaymentQRCode();

  Future<Result<CreditTopUp, Failure>> requestTopUp({
    required int amount,
    required String payerReference,
    required Uint8List proof,
    required String proofContentType,
    required String idempotencyKey,
  });
}
