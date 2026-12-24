import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:passenger/src/features/booking/domain/entities/fare_discount.dart';
import 'package:passenger/src/features/booking/domain/entities/fare_estimate.dart';
import 'package:passenger/src/features/booking/domain/repositories/fare_repository.dart';

part 'fare_estimate_cubit.freezed.dart';

@freezed
sealed class FareEstimateState with _$FareEstimateState {
  const factory FareEstimateState.initial() = FareEstimateInitial;

  const factory FareEstimateState.loading() = FareEstimateLoading;

  const factory FareEstimateState.loaded(FareEstimate value) =
      FareEstimateLoaded;

  const factory FareEstimateState.failure(String message) = FareEstimateFailure;
}

class FareEstimateCubit extends Cubit<FareEstimateState> {
  FareEstimateCubit({required this._repository})
    : super(const FareEstimateInitial());

  final FareRepository _repository;
  Future<void>? _activeRequest;
  Object? _activeRequestKey;
  int _requestRevision = 0;

  Future<void> estimate({
    required double distanceKm,
    required double durationMinutes,
    required double originLatitude,
    required double originLongitude,
    required double destinationLatitude,
    required double destinationLongitude,
    FareDiscount discount = FareDiscount.none,
    int passengerCount = 1,
  }) {
    final requestKey = Object.hash(
      distanceKm,
      durationMinutes,
      originLatitude,
      originLongitude,
      destinationLatitude,
      destinationLongitude,
      discount,
      passengerCount,
    );
    final activeRequest = _activeRequest;
    if (activeRequest != null && _activeRequestKey == requestKey) {
      return activeRequest;
    }

    final revision = ++_requestRevision;
    final request = _runEstimate(
      revision,
      distanceKm: distanceKm,
      durationMinutes: durationMinutes,
      originLatitude: originLatitude,
      originLongitude: originLongitude,
      destinationLatitude: destinationLatitude,
      destinationLongitude: destinationLongitude,
      discount: discount,
      passengerCount: passengerCount,
    );
    _activeRequest = request;
    _activeRequestKey = requestKey;
    unawaited(
      request.whenComplete(() {
        if (identical(_activeRequest, request)) {
          _activeRequest = null;
          _activeRequestKey = null;
        }
      }),
    );
    return request;
  }

  Future<void> _runEstimate(
    int revision, {
    required double distanceKm,
    required double durationMinutes,
    required double originLatitude,
    required double originLongitude,
    required double destinationLatitude,
    required double destinationLongitude,
    required FareDiscount discount,
    required int passengerCount,
  }) async {
    if (!isClosed) emit(const FareEstimateLoading());

    try {
      final result = await _repository.estimateFare(
        distanceKm: distanceKm,
        durationMinutes: durationMinutes,
        originLatitude: originLatitude,
        originLongitude: originLongitude,
        destinationLatitude: destinationLatitude,
        destinationLongitude: destinationLongitude,
        discount: discount,
        passengerCount: passengerCount,
      );
      if (isClosed || revision != _requestRevision) return;
      result.fold(
        (failure) =>
            emit(FareEstimateFailure(ErrorHandler.getErrorMessage(failure))),
        (value) => emit(FareEstimateLoaded(value)),
      );
    } catch (error) {
      if (!isClosed && revision == _requestRevision) {
        emit(FareEstimateFailure(ErrorHandler.getErrorMessage(error)));
      }
    }
  }
}
