import 'package:driver/src/features/performance/domain/entities/performance_stats.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'performance_state.freezed.dart';

@freezed
sealed class PerformanceState with _$PerformanceState {
  const factory PerformanceState.initial({PerformanceStats? stats}) =
      PerformanceInitial;

  const factory PerformanceState.loading({PerformanceStats? stats}) =
      PerformanceLoading;

  const factory PerformanceState.loaded(PerformanceStats stats) =
      PerformanceLoaded;

  const factory PerformanceState.failure({
    PerformanceStats? stats,
    required String message,
  }) = PerformanceFailure;

  const PerformanceState._();

  bool get isLoading => this is PerformanceLoading;

  String? get errorMessage => switch (this) {
    PerformanceFailure(:final message) => message,
    PerformanceInitial() || PerformanceLoading() || PerformanceLoaded() => null,
  };
}
