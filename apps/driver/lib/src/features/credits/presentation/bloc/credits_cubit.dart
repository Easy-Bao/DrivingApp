import 'package:driver/src/features/credits/domain/repositories/credits_repository.dart';
import 'package:driver/src/features/credits/presentation/bloc/credits_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';

class CreditsCubit({required this._repository}) extends Cubit<CreditsState> {
  final CreditsRepository _repository;
  int _generation = 0;

  this : super(const CreditsState());

  Future<void> load() async {
    if (isClosed || state.isLoading) return;
    final generation = ++_generation;
    emit(state.copyWith(isLoading: true, errorMessage: null));

    final (summaryResult, entriesResult, topUpsResult) = await (
      _repository.fetchSummary(),
      _repository.fetchEntries(),
      _repository.fetchTopUps(),
    ).wait;
    if (isClosed || generation != _generation) return;

    switch ((summaryResult, entriesResult, topUpsResult)) {
      case (
        Ok(value: final summary),
        Ok(value: final page),
        Ok(value: final topUps),
      ):
        emit(
          state.copyWith(
            summary: summary,
            entries: page.entries,
            topUps: topUps,
            nextBefore: page.nextBefore,
            isLoading: false,
            isLoadingMore: false,
            errorMessage: null,
            loadMoreErrorMessage: null,
          ),
        );
      case (
        Ok(value: final summary),
        Ok(value: final page),
        Err(:final failure),
      ):
        emit(
          state.copyWith(
            summary: summary,
            entries: page.entries,
            nextBefore: page.nextBefore,
            isLoading: false,
            isLoadingMore: false,
            errorMessage: ErrorHandler.getErrorMessage(failure),
            loadMoreErrorMessage: null,
          ),
        );
      case (Err(:final failure), _, _) || (_, Err(:final failure), _):
        emit(
          state.copyWith(
            isLoading: false,
            isLoadingMore: false,
            errorMessage: ErrorHandler.getErrorMessage(failure),
          ),
        );
    }
  }

  Future<void> loadMore() async {
    final before = state.nextBefore;
    if (isClosed || before == null || state.isLoading || state.isLoadingMore) {
      return;
    }
    final generation = _generation;
    emit(state.copyWith(isLoadingMore: true, loadMoreErrorMessage: null));

    final result = await _repository.fetchEntries(before: before);
    if (isClosed || generation != _generation) return;
    switch (result) {
      case Ok(value: final page):
        emit(
          state.copyWith(
            entries: [...state.entries, ...page.entries],
            nextBefore: page.nextBefore,
            isLoadingMore: false,
          ),
        );
      case Err(:final failure):
        emit(
          state.copyWith(
            isLoadingMore: false,
            loadMoreErrorMessage: ErrorHandler.getErrorMessage(failure),
          ),
        );
    }
  }

  void dismissError() {
    if (isClosed || state.errorMessage == null) return;
    emit(state.copyWith(errorMessage: null));
  }
}
