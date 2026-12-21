import 'package:driver/src/features/earnings/domain/entities/earnings_summary.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'earnings_state.freezed.dart';

@freezed
abstract class EarningsState with _$EarningsState {
  const factory EarningsState({
    @Default(false) bool isLoading,
    EarningsSummary? data,
    String? errorMessage,
  }) = _EarningsState;
}
