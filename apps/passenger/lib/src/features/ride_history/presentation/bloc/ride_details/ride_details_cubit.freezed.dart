// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ride_details_cubit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RideDetailsState {
  String get rideId;
  bool get isLoading;
  RideSnapshot? get ride;
  RideCounterparty? get counterparty;
  String get passengerId;
  String? get errorMessage;
  DriverReview? get submittedReview;
  bool get hasLoadedReview;
  bool get isLoadingReview;
  bool get isSubmittingReview;
  String? get reviewErrorMessage;
  String? get ratingErrorMessage;

  /// Create a copy of RideDetailsState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideDetailsStateCopyWith<RideDetailsState> get copyWith =>
      _$RideDetailsStateCopyWithImpl<RideDetailsState>(
        this as RideDetailsState,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as RideDetailsState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideDetailsState &&
            (identical(other.rideId, _this.rideId) ||
                other.rideId == _this.rideId) &&
            (identical(other.isLoading, _this.isLoading) ||
                other.isLoading == _this.isLoading) &&
            (identical(other.ride, _this.ride) || other.ride == _this.ride) &&
            (identical(other.counterparty, _this.counterparty) ||
                other.counterparty == _this.counterparty) &&
            (identical(other.passengerId, _this.passengerId) ||
                other.passengerId == _this.passengerId) &&
            (identical(other.errorMessage, _this.errorMessage) ||
                other.errorMessage == _this.errorMessage) &&
            (identical(other.submittedReview, _this.submittedReview) ||
                other.submittedReview == _this.submittedReview) &&
            (identical(other.hasLoadedReview, _this.hasLoadedReview) ||
                other.hasLoadedReview == _this.hasLoadedReview) &&
            (identical(other.isLoadingReview, _this.isLoadingReview) ||
                other.isLoadingReview == _this.isLoadingReview) &&
            (identical(other.isSubmittingReview, _this.isSubmittingReview) ||
                other.isSubmittingReview == _this.isSubmittingReview) &&
            (identical(other.reviewErrorMessage, _this.reviewErrorMessage) ||
                other.reviewErrorMessage == _this.reviewErrorMessage) &&
            (identical(other.ratingErrorMessage, _this.ratingErrorMessage) ||
                other.ratingErrorMessage == _this.ratingErrorMessage));
  }

  @override
  int get hashCode {
    final _this = this as RideDetailsState;
    return Object.hash(
      runtimeType,
      _this.rideId,
      _this.isLoading,
      _this.ride,
      _this.counterparty,
      _this.passengerId,
      _this.errorMessage,
      _this.submittedReview,
      _this.hasLoadedReview,
      _this.isLoadingReview,
      _this.isSubmittingReview,
      _this.reviewErrorMessage,
      _this.ratingErrorMessage,
    );
  }

  @override
  String toString() {
    final _this = this as RideDetailsState;
    return 'RideDetailsState(rideId: ${_this.rideId}, isLoading: ${_this.isLoading}, ride: ${_this.ride}, counterparty: ${_this.counterparty}, passengerId: ${_this.passengerId}, errorMessage: ${_this.errorMessage}, submittedReview: ${_this.submittedReview}, hasLoadedReview: ${_this.hasLoadedReview}, isLoadingReview: ${_this.isLoadingReview}, isSubmittingReview: ${_this.isSubmittingReview}, reviewErrorMessage: ${_this.reviewErrorMessage}, ratingErrorMessage: ${_this.ratingErrorMessage})';
  }
}

/// @nodoc
abstract mixin class $RideDetailsStateCopyWith<$Res> {
  factory $RideDetailsStateCopyWith(
    RideDetailsState value,
    $Res Function(RideDetailsState) _then,
  ) = _$RideDetailsStateCopyWithImpl;
  @useResult
  $Res call({
    String rideId,
    bool isLoading,
    RideSnapshot? ride,
    RideCounterparty? counterparty,
    String passengerId,
    String? errorMessage,
    DriverReview? submittedReview,
    bool hasLoadedReview,
    bool isLoadingReview,
    bool isSubmittingReview,
    String? reviewErrorMessage,
    String? ratingErrorMessage,
  });

  $RideSnapshotCopyWith<$Res>? get ride;
  $RideCounterpartyCopyWith<$Res>? get counterparty;
}

/// @nodoc
class _$RideDetailsStateCopyWithImpl<$Res>
    implements $RideDetailsStateCopyWith<$Res> {
  _$RideDetailsStateCopyWithImpl(this._self, this._then);

  final RideDetailsState _self;
  final $Res Function(RideDetailsState) _then;

  /// Create a copy of RideDetailsState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? rideId = null,
    Object? isLoading = null,
    Object? ride = freezed,
    Object? counterparty = freezed,
    Object? passengerId = null,
    Object? errorMessage = freezed,
    Object? submittedReview = freezed,
    Object? hasLoadedReview = null,
    Object? isLoadingReview = null,
    Object? isSubmittingReview = null,
    Object? reviewErrorMessage = freezed,
    Object? ratingErrorMessage = freezed,
  }) {
    return _then(
      RideDetailsState(
        rideId: null == rideId
            ? _self.rideId
            : rideId // ignore: cast_nullable_to_non_nullable
                  as String,
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        ride: freezed == ride
            ? _self.ride
            : ride // ignore: cast_nullable_to_non_nullable
                  as RideSnapshot?,
        counterparty: freezed == counterparty
            ? _self.counterparty
            : counterparty // ignore: cast_nullable_to_non_nullable
                  as RideCounterparty?,
        passengerId: null == passengerId
            ? _self.passengerId
            : passengerId // ignore: cast_nullable_to_non_nullable
                  as String,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        submittedReview: freezed == submittedReview
            ? _self.submittedReview
            : submittedReview // ignore: cast_nullable_to_non_nullable
                  as DriverReview?,
        hasLoadedReview: null == hasLoadedReview
            ? _self.hasLoadedReview
            : hasLoadedReview // ignore: cast_nullable_to_non_nullable
                  as bool,
        isLoadingReview: null == isLoadingReview
            ? _self.isLoadingReview
            : isLoadingReview // ignore: cast_nullable_to_non_nullable
                  as bool,
        isSubmittingReview: null == isSubmittingReview
            ? _self.isSubmittingReview
            : isSubmittingReview // ignore: cast_nullable_to_non_nullable
                  as bool,
        reviewErrorMessage: freezed == reviewErrorMessage
            ? _self.reviewErrorMessage
            : reviewErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        ratingErrorMessage: freezed == ratingErrorMessage
            ? _self.ratingErrorMessage
            : ratingErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }

  /// Create a copy of RideDetailsState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RideSnapshotCopyWith<$Res>? get ride {
    if (_self.ride == null) {
      return null;
    }

    return $RideSnapshotCopyWith<$Res>(_self.ride!, (value) {
      return _then(_self.copyWith(ride: value));
    });
  }

  /// Create a copy of RideDetailsState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RideCounterpartyCopyWith<$Res>? get counterparty {
    if (_self.counterparty == null) {
      return null;
    }

    return $RideCounterpartyCopyWith<$Res>(_self.counterparty!, (value) {
      return _then(_self.copyWith(counterparty: value));
    });
  }
}

/// @nodoc

class _RideDetailsState extends RideDetailsState {
  const _RideDetailsState({
    this.rideId = '',
    this.isLoading = false,
    this.ride,
    this.counterparty,
    this.passengerId = '',
    this.errorMessage,
    this.submittedReview,
    this.hasLoadedReview = false,
    this.isLoadingReview = false,
    this.isSubmittingReview = false,
    this.reviewErrorMessage,
    this.ratingErrorMessage,
  }) : super._();

  @override
  @JsonKey()
  final String rideId;
  @override
  @JsonKey()
  final bool isLoading;
  @override
  final RideSnapshot? ride;
  @override
  final RideCounterparty? counterparty;
  @override
  @JsonKey()
  final String passengerId;
  @override
  final String? errorMessage;
  @override
  final DriverReview? submittedReview;
  @override
  @JsonKey()
  final bool hasLoadedReview;
  @override
  @JsonKey()
  final bool isLoadingReview;
  @override
  @JsonKey()
  final bool isSubmittingReview;
  @override
  final String? reviewErrorMessage;
  @override
  final String? ratingErrorMessage;

  /// Create a copy of RideDetailsState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RideDetailsStateCopyWith<_RideDetailsState> get copyWith =>
      __$RideDetailsStateCopyWithImpl<_RideDetailsState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RideDetailsState &&
            (identical(other.rideId, rideId) || other.rideId == rideId) &&
            (identical(other.isLoading, isLoading) ||
                other.isLoading == isLoading) &&
            (identical(other.ride, ride) || other.ride == ride) &&
            (identical(other.counterparty, counterparty) ||
                other.counterparty == counterparty) &&
            (identical(other.passengerId, passengerId) ||
                other.passengerId == passengerId) &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage) &&
            (identical(other.submittedReview, submittedReview) ||
                other.submittedReview == submittedReview) &&
            (identical(other.hasLoadedReview, hasLoadedReview) ||
                other.hasLoadedReview == hasLoadedReview) &&
            (identical(other.isLoadingReview, isLoadingReview) ||
                other.isLoadingReview == isLoadingReview) &&
            (identical(other.isSubmittingReview, isSubmittingReview) ||
                other.isSubmittingReview == isSubmittingReview) &&
            (identical(other.reviewErrorMessage, reviewErrorMessage) ||
                other.reviewErrorMessage == reviewErrorMessage) &&
            (identical(other.ratingErrorMessage, ratingErrorMessage) ||
                other.ratingErrorMessage == ratingErrorMessage));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      rideId,
      isLoading,
      ride,
      counterparty,
      passengerId,
      errorMessage,
      submittedReview,
      hasLoadedReview,
      isLoadingReview,
      isSubmittingReview,
      reviewErrorMessage,
      ratingErrorMessage,
    );
  }

  @override
  String toString() {
    return 'RideDetailsState(rideId: $rideId, isLoading: $isLoading, ride: $ride, counterparty: $counterparty, passengerId: $passengerId, errorMessage: $errorMessage, submittedReview: $submittedReview, hasLoadedReview: $hasLoadedReview, isLoadingReview: $isLoadingReview, isSubmittingReview: $isSubmittingReview, reviewErrorMessage: $reviewErrorMessage, ratingErrorMessage: $ratingErrorMessage)';
  }
}

/// @nodoc
abstract mixin class _$RideDetailsStateCopyWith<$Res>
    implements $RideDetailsStateCopyWith<$Res> {
  factory _$RideDetailsStateCopyWith(
    _RideDetailsState value,
    $Res Function(_RideDetailsState) _then,
  ) = __$RideDetailsStateCopyWithImpl;
  @override
  @useResult
  $Res call({
    String rideId,
    bool isLoading,
    RideSnapshot? ride,
    RideCounterparty? counterparty,
    String passengerId,
    String? errorMessage,
    DriverReview? submittedReview,
    bool hasLoadedReview,
    bool isLoadingReview,
    bool isSubmittingReview,
    String? reviewErrorMessage,
    String? ratingErrorMessage,
  });

  @override
  $RideSnapshotCopyWith<$Res>? get ride;
  @override
  $RideCounterpartyCopyWith<$Res>? get counterparty;
}

/// @nodoc
class __$RideDetailsStateCopyWithImpl<$Res>
    implements _$RideDetailsStateCopyWith<$Res> {
  __$RideDetailsStateCopyWithImpl(this._self, this._then);

  final _RideDetailsState _self;
  final $Res Function(_RideDetailsState) _then;

  /// Create a copy of RideDetailsState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? rideId = null,
    Object? isLoading = null,
    Object? ride = freezed,
    Object? counterparty = freezed,
    Object? passengerId = null,
    Object? errorMessage = freezed,
    Object? submittedReview = freezed,
    Object? hasLoadedReview = null,
    Object? isLoadingReview = null,
    Object? isSubmittingReview = null,
    Object? reviewErrorMessage = freezed,
    Object? ratingErrorMessage = freezed,
  }) {
    return _then(
      _RideDetailsState(
        rideId: null == rideId
            ? _self.rideId
            : rideId // ignore: cast_nullable_to_non_nullable
                  as String,
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        ride: freezed == ride
            ? _self.ride
            : ride // ignore: cast_nullable_to_non_nullable
                  as RideSnapshot?,
        counterparty: freezed == counterparty
            ? _self.counterparty
            : counterparty // ignore: cast_nullable_to_non_nullable
                  as RideCounterparty?,
        passengerId: null == passengerId
            ? _self.passengerId
            : passengerId // ignore: cast_nullable_to_non_nullable
                  as String,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        submittedReview: freezed == submittedReview
            ? _self.submittedReview
            : submittedReview // ignore: cast_nullable_to_non_nullable
                  as DriverReview?,
        hasLoadedReview: null == hasLoadedReview
            ? _self.hasLoadedReview
            : hasLoadedReview // ignore: cast_nullable_to_non_nullable
                  as bool,
        isLoadingReview: null == isLoadingReview
            ? _self.isLoadingReview
            : isLoadingReview // ignore: cast_nullable_to_non_nullable
                  as bool,
        isSubmittingReview: null == isSubmittingReview
            ? _self.isSubmittingReview
            : isSubmittingReview // ignore: cast_nullable_to_non_nullable
                  as bool,
        reviewErrorMessage: freezed == reviewErrorMessage
            ? _self.reviewErrorMessage
            : reviewErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        ratingErrorMessage: freezed == ratingErrorMessage
            ? _self.ratingErrorMessage
            : ratingErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }

  /// Create a copy of RideDetailsState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RideSnapshotCopyWith<$Res>? get ride {
    if (_self.ride == null) {
      return null;
    }

    return $RideSnapshotCopyWith<$Res>(_self.ride!, (value) {
      return _then(_self.copyWith(ride: value));
    });
  }

  /// Create a copy of RideDetailsState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $RideCounterpartyCopyWith<$Res>? get counterparty {
    if (_self.counterparty == null) {
      return null;
    }

    return $RideCounterpartyCopyWith<$Res>(_self.counterparty!, (value) {
      return _then(_self.copyWith(counterparty: value));
    });
  }
}
