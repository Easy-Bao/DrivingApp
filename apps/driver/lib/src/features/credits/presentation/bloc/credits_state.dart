import 'package:driver/src/features/credits/domain/entities/credit_entry.dart';
import 'package:driver/src/features/credits/domain/entities/credit_summary.dart';
import 'package:driver/src/features/credits/domain/entities/credit_top_up.dart';
import 'package:equatable/equatable.dart';

class const CreditsState({
  this.summary,
  this.entries = const <CreditEntry>[],
  this.topUps = const <CreditTopUp>[],
  this.nextBefore,
  this.isLoading = false,
  this.isLoadingMore = false,
  this.errorMessage,
  this.loadMoreErrorMessage,
}) extends Equatable {
  static const _unset = Object();

  final CreditSummary? summary;
  final List<CreditEntry> entries;
  final List<CreditTopUp> topUps;
  final int? nextBefore;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;
  final String? loadMoreErrorMessage;

  bool get hasMore => nextBefore != null;

  CreditsState copyWith({
    CreditSummary? summary,
    List<CreditEntry>? entries,
    List<CreditTopUp>? topUps,
    Object? nextBefore = _unset,
    bool? isLoading,
    bool? isLoadingMore,
    Object? errorMessage = _unset,
    Object? loadMoreErrorMessage = _unset,
  }) => CreditsState(
    summary: summary ?? this.summary,
    entries: entries ?? this.entries,
    topUps: topUps ?? this.topUps,
    nextBefore: identical(nextBefore, _unset)
        ? this.nextBefore
        : nextBefore as int?,
    isLoading: isLoading ?? this.isLoading,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    errorMessage: identical(errorMessage, _unset)
        ? this.errorMessage
        : errorMessage as String?,
    loadMoreErrorMessage: identical(loadMoreErrorMessage, _unset)
        ? this.loadMoreErrorMessage
        : loadMoreErrorMessage as String?,
  );

  @override
  List<Object?> get props => [
    summary,
    entries,
    topUps,
    nextBefore,
    isLoading,
    isLoadingMore,
    errorMessage,
    loadMoreErrorMessage,
  ];
}
