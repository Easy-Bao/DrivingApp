import 'package:driver/src/features/credits/domain/entities/credit_entry.dart';
import 'package:driver/src/features/credits/domain/entities/credit_summary.dart';
import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'credits_state.freezed.dart';

@freezed
abstract class CreditsState with _$CreditsState {
  const factory CreditsState({
    CreditSummary? summary,
    @Default(<CreditEntry>[]) List<CreditEntry> entries,
    @Default(<CreditTopUp>[]) List<CreditTopUp> topUps,
    int? nextBefore,
    @Default(false) bool isLoading,
    @Default(false) bool isLoadingMore,
    String? errorMessage,
    String? loadMoreErrorMessage,
  }) = _CreditsState;

  const CreditsState._();

  bool get hasMore => nextBefore != null;
}
