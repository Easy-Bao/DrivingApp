import 'package:core_domain/core_domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/active_ride/domain/repositories/track_repository.dart';
import 'package:passenger/src/features/driver_profile/domain/entities/driver_review.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_profile_repository.dart';

part 'ride_details_cubit.freezed.dart';

@freezed
abstract class RideDetailsState with _$RideDetailsState {
  const factory RideDetailsState({
    @Default('') String rideId,
    @Default(false) bool isLoading,
    RideSnapshot? ride,
    RideCounterparty? counterparty,
    @Default('') String passengerId,
    String? errorMessage,
    DriverReview? submittedReview,
    @Default(false) bool hasLoadedReview,
    @Default(false) bool isLoadingReview,
    @Default(false) bool isSubmittingReview,
    String? reviewErrorMessage,
    String? ratingErrorMessage,
  }) = _RideDetailsState;

  const RideDetailsState._();

  bool get canContactCounterparty =>
      counterparty?.contactAllowed == true &&
      counterparty?.userId.isNotEmpty == true;
}

class RideDetailsCubit extends Cubit<RideDetailsState> {
  RideDetailsCubit({
    required TrackRepository repository,
    required SessionStore sessionService,
    required DriverProfileRepository profileRepository,
  }) : this._(repository, sessionService, profileRepository);

  RideDetailsCubit._(
    this._repository,
    this._sessionService,
    this._profileRepository,
  ) : super(const RideDetailsState());

  final TrackRepository _repository;
  final SessionStore _sessionService;
  final DriverProfileRepository _profileRepository;
  Future<void>? _loadRequest;
  Future<void>? _reviewRequest;
  String? _loadedReviewRideId;
  String? _attemptedReviewRideId;

  Future<void> load(String rideId, {bool force = false}) async {
    final normalizedRideId = rideId.trim();
    if (normalizedRideId.isEmpty || isClosed) return;
    if (state.rideId == normalizedRideId && state.isLoading) {
      return;
    }
    if (!force &&
        state.rideId == normalizedRideId &&
        state.ride != null &&
        state.counterparty != null) {
      return;
    }

    final currentRequest = _loadRequest;
    if (currentRequest != null) {
      await currentRequest;
      return;
    }

    final request = _load(normalizedRideId);
    _loadRequest = request;
    try {
      await request;
    } finally {
      if (identical(_loadRequest, request)) _loadRequest = null;
    }
  }

  Future<void> _load(String rideId) async {
    final sameRide = state.rideId == rideId;
    if (!sameRide) {
      _loadedReviewRideId = null;
      _attemptedReviewRideId = null;
    }
    emit(
      RideDetailsState(
        rideId: rideId,
        isLoading: true,
        ride: sameRide ? state.ride : null,
        counterparty: sameRide ? state.counterparty : null,
        passengerId: sameRide ? state.passengerId : '',
        submittedReview: sameRide ? state.submittedReview : null,
        hasLoadedReview: sameRide && state.hasLoadedReview,
        isLoadingReview: sameRide && state.isLoadingReview,
        isSubmittingReview: sameRide && state.isSubmittingReview,
        reviewErrorMessage: sameRide ? state.reviewErrorMessage : null,
        ratingErrorMessage: sameRide ? state.ratingErrorMessage : null,
      ),
    );

    try {
      final passengerIdFuture = _sessionService.readPassengerId();
      final rideFuture = _repository.fetchRideResult(rideId);
      final counterpartyFuture = _repository.fetchCounterpartyResult(rideId);

      final passengerId = await passengerIdFuture ?? '';
      RideSnapshot? ride;
      RideCounterparty? counterparty;
      Failure? firstFailure;
      switch (await rideFuture) {
        case Err(:final failure):
          firstFailure ??= failure;
        case Ok(:final value):
          ride = value;
      }
      switch (await counterpartyFuture) {
        case Err(:final failure):
          firstFailure ??= failure;
        case Ok(:final value):
          counterparty = value;
      }

      if (isClosed) return;
      final preserveReview = state.rideId == rideId;
      emit(
        RideDetailsState(
          rideId: rideId,
          ride: ride,
          counterparty: counterparty,
          passengerId: passengerId,
          errorMessage: ride == null && counterparty == null
              ? ErrorHandler.getErrorMessage(
                  firstFailure ??
                      const ServerFailure(
                        'Ride details are temporarily unavailable.',
                      ),
                )
              : null,
          submittedReview: preserveReview ? state.submittedReview : null,
          hasLoadedReview: preserveReview && state.hasLoadedReview,
          isLoadingReview: preserveReview && state.isLoadingReview,
          isSubmittingReview: preserveReview && state.isSubmittingReview,
          reviewErrorMessage: preserveReview ? state.reviewErrorMessage : null,
          ratingErrorMessage: preserveReview ? state.ratingErrorMessage : null,
        ),
      );
    } catch (error, stackTrace) {
      if (!isClosed) {
        final preserveReview = state.rideId == rideId;
        emit(
          RideDetailsState(
            rideId: rideId,
            errorMessage: ErrorHandler.getErrorMessage(error, stackTrace),
            submittedReview: preserveReview ? state.submittedReview : null,
            hasLoadedReview: preserveReview && state.hasLoadedReview,
            isLoadingReview: preserveReview && state.isLoadingReview,
            isSubmittingReview: preserveReview && state.isSubmittingReview,
            reviewErrorMessage: preserveReview
                ? state.reviewErrorMessage
                : null,
            ratingErrorMessage: preserveReview
                ? state.ratingErrorMessage
                : null,
          ),
        );
      }
    }
  }

  Future<void> loadMyReview(String rideId, {bool refresh = false}) async {
    final normalizedRideId = rideId.trim();
    if (normalizedRideId.isEmpty ||
        isClosed ||
        state.rideId != normalizedRideId ||
        state.isLoadingReview ||
        state.submittedReview != null ||
        (!refresh &&
            (_loadedReviewRideId == normalizedRideId ||
                _attemptedReviewRideId == normalizedRideId))) {
      return;
    }

    final currentRequest = _reviewRequest;
    if (currentRequest != null) {
      await currentRequest;
      return;
    }

    final request = _fetchMyReview(normalizedRideId);
    _reviewRequest = request;
    try {
      await request;
    } finally {
      if (identical(_reviewRequest, request)) _reviewRequest = null;
    }
  }

  Future<void> _fetchMyReview(String rideId) async {
    _attemptedReviewRideId = rideId;
    emit(
      state.copyWith(
        isLoadingReview: true,
        reviewErrorMessage: null,
        ratingErrorMessage: null,
      ),
    );

    final result = await _profileRepository.fetchMyRideReviewResult(rideId);
    if (isClosed || state.rideId != rideId) return;

    switch (result) {
      case Ok<DriverReview?, DomainFailure>(:final value):
        _loadedReviewRideId = rideId;
        emit(
          state.copyWith(
            submittedReview: value,
            hasLoadedReview: true,
            isLoadingReview: false,
          ),
        );
      case Err<DriverReview?, DomainFailure>(:final failure):
        emit(
          state.copyWith(
            isLoadingReview: false,
            reviewErrorMessage: ErrorHandler.getErrorMessage(failure),
          ),
        );
    }
  }

  Future<void> submitRating({
    required String driverId,
    required String rideId,
    required int rating,
    required String comment,
  }) async {
    final normalizedRideId = rideId.trim();
    final normalizedDriverId = driverId.trim();
    if (normalizedRideId.isEmpty ||
        normalizedDriverId.isEmpty ||
        normalizedRideId != state.rideId ||
        rating < 1 ||
        rating > 5 ||
        isClosed ||
        state.isLoadingReview ||
        state.isSubmittingReview ||
        state.submittedReview != null ||
        _loadedReviewRideId != normalizedRideId) {
      return;
    }

    emit(state.copyWith(isSubmittingReview: true, ratingErrorMessage: null));
    final trimmedComment = comment.trim();
    final result = await _profileRepository.submitReviewResult(
      driverId: normalizedDriverId,
      rideId: normalizedRideId,
      rating: rating.toDouble(),
      comment: trimmedComment,
    );
    if (isClosed || state.rideId != normalizedRideId) return;

    switch (result) {
      case Ok<void, DomainFailure>():
        _loadedReviewRideId = normalizedRideId;
        emit(
          state.copyWith(
            submittedReview: DriverReview(
              passengerName: '',
              comment: trimmedComment,
              rating: rating.toDouble(),
            ),
            hasLoadedReview: true,
            isSubmittingReview: false,
          ),
        );
      case Err<void, DomainFailure>(:final failure):
        emit(
          state.copyWith(
            isSubmittingReview: false,
            ratingErrorMessage: ErrorHandler.getErrorMessage(failure),
          ),
        );
    }
  }
}
