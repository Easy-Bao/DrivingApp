import 'package:driver/src/features/credits/domain/entities/credit_entry.dart';
import 'package:driver/src/features/credits/domain/entities/credit_summary.dart';
import 'package:foundation/foundation.dart';

abstract interface class CreditsRepository {
  Future<Result<CreditSummary, Failure>> fetchSummary();

  Future<Result<CreditEntryPage, Failure>> fetchEntries({int? before});
}
