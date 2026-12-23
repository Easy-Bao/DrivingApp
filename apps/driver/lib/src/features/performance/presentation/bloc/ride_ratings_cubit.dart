import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/features/performance/domain/repositories/performance_repository.dart';
import 'package:driver/src/features/performance/presentation/bloc/ride_ratings_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';

class RideRatingsCubit({
  required this._repository,
  required this._sessionService,
}) extends Cubit<RideRatingsState> {
  this : super(const RideRatingsState());

  final PerformanceRepository _repository;
  final SessionStore _sessionService;
  String? _requestedCursor;

  Future<void> load() => _load(cursor: null);

  Future<void> loadMore() async {
    if (state.nextCursor case final cursor?) await _load(cursor: cursor);
  }

  Future<void> retry() => _load(cursor: _requestedCursor);

  Future<void> _load({required String? cursor}) async {
    if (isClosed || state.isLoading) return;
    _requestedCursor = cursor;
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final driverId = (await _sessionService.readDriverId() ?? '').trim();
      if (driverId.isEmpty) {
        return _fail('Your driver session is unavailable.');
      }
      final result = await _repository.fetchRatings(driverId, cursor: cursor);
      if (isClosed) return;
      result.fold(
        (failure) => _fail(ErrorHandler.getErrorMessage(failure)),
        (page) => emit(
          RideRatingsState(
            ratings: [if (cursor != null) ...state.ratings, ...page.items],
            nextCursor: page.nextCursor,
          ),
        ),
      );
    } catch (error) {
      _fail(ErrorHandler.getErrorMessage(error));
    }
  }

  void _fail(String message) {
    if (isClosed) return;
    emit(state.copyWith(isLoading: false, errorMessage: message));
  }
}
