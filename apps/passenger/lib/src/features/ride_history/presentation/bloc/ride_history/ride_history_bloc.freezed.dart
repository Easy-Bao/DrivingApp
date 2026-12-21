// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ride_history_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RideHistoryEvent {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is RideHistoryEvent);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'RideHistoryEvent()';
  }
}

/// @nodoc
class $RideHistoryEventCopyWith<$Res> {
  $RideHistoryEventCopyWith(
    RideHistoryEvent _,
    $Res Function(RideHistoryEvent) __,
  );
}

/// @nodoc

class LoadRideHistoryEvent implements RideHistoryEvent {
  const LoadRideHistoryEvent({required this.passengerId});

  final String passengerId;

  /// Create a copy of RideHistoryEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $LoadRideHistoryEventCopyWith<LoadRideHistoryEvent> get copyWith =>
      _$LoadRideHistoryEventCopyWithImpl<LoadRideHistoryEvent>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is LoadRideHistoryEvent &&
            (identical(other.passengerId, passengerId) ||
                other.passengerId == passengerId));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, passengerId);
  }

  @override
  String toString() {
    return 'RideHistoryEvent.load(passengerId: $passengerId)';
  }
}

/// @nodoc
abstract mixin class $LoadRideHistoryEventCopyWith<$Res>
    implements $RideHistoryEventCopyWith<$Res> {
  factory $LoadRideHistoryEventCopyWith(
    LoadRideHistoryEvent value,
    $Res Function(LoadRideHistoryEvent) _then,
  ) = _$LoadRideHistoryEventCopyWithImpl;
  @useResult
  $Res call({String passengerId});
}

/// @nodoc
class _$LoadRideHistoryEventCopyWithImpl<$Res>
    implements $LoadRideHistoryEventCopyWith<$Res> {
  _$LoadRideHistoryEventCopyWithImpl(this._self, this._then);

  final LoadRideHistoryEvent _self;
  final $Res Function(LoadRideHistoryEvent) _then;

  /// Create a copy of RideHistoryEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? passengerId = null}) {
    return _then(
      LoadRideHistoryEvent(
        passengerId: null == passengerId
            ? _self.passengerId
            : passengerId // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class RefreshRideHistoryEvent implements RideHistoryEvent {
  const RefreshRideHistoryEvent({required this.passengerId, this.completer});

  final String passengerId;
  final Completer<void>? completer;

  /// Create a copy of RideHistoryEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RefreshRideHistoryEventCopyWith<RefreshRideHistoryEvent> get copyWith =>
      _$RefreshRideHistoryEventCopyWithImpl<RefreshRideHistoryEvent>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RefreshRideHistoryEvent &&
            (identical(other.passengerId, passengerId) ||
                other.passengerId == passengerId) &&
            (identical(other.completer, completer) ||
                other.completer == completer));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, passengerId, completer);
  }

  @override
  String toString() {
    return 'RideHistoryEvent.refresh(passengerId: $passengerId, completer: $completer)';
  }
}

/// @nodoc
abstract mixin class $RefreshRideHistoryEventCopyWith<$Res>
    implements $RideHistoryEventCopyWith<$Res> {
  factory $RefreshRideHistoryEventCopyWith(
    RefreshRideHistoryEvent value,
    $Res Function(RefreshRideHistoryEvent) _then,
  ) = _$RefreshRideHistoryEventCopyWithImpl;
  @useResult
  $Res call({String passengerId, Completer<void>? completer});
}

/// @nodoc
class _$RefreshRideHistoryEventCopyWithImpl<$Res>
    implements $RefreshRideHistoryEventCopyWith<$Res> {
  _$RefreshRideHistoryEventCopyWithImpl(this._self, this._then);

  final RefreshRideHistoryEvent _self;
  final $Res Function(RefreshRideHistoryEvent) _then;

  /// Create a copy of RideHistoryEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? passengerId = null, Object? completer = freezed}) {
    return _then(
      RefreshRideHistoryEvent(
        passengerId: null == passengerId
            ? _self.passengerId
            : passengerId // ignore: cast_nullable_to_non_nullable
                  as String,
        completer: freezed == completer
            ? _self.completer
            : completer // ignore: cast_nullable_to_non_nullable
                  as Completer<void>?,
      ),
    );
  }
}

/// @nodoc

class LoadMoreRideHistoryEvent implements RideHistoryEvent {
  const LoadMoreRideHistoryEvent({required this.passengerId});

  final String passengerId;

  /// Create a copy of RideHistoryEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $LoadMoreRideHistoryEventCopyWith<LoadMoreRideHistoryEvent> get copyWith =>
      _$LoadMoreRideHistoryEventCopyWithImpl<LoadMoreRideHistoryEvent>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is LoadMoreRideHistoryEvent &&
            (identical(other.passengerId, passengerId) ||
                other.passengerId == passengerId));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, passengerId);
  }

  @override
  String toString() {
    return 'RideHistoryEvent.loadMore(passengerId: $passengerId)';
  }
}

/// @nodoc
abstract mixin class $LoadMoreRideHistoryEventCopyWith<$Res>
    implements $RideHistoryEventCopyWith<$Res> {
  factory $LoadMoreRideHistoryEventCopyWith(
    LoadMoreRideHistoryEvent value,
    $Res Function(LoadMoreRideHistoryEvent) _then,
  ) = _$LoadMoreRideHistoryEventCopyWithImpl;
  @useResult
  $Res call({String passengerId});
}

/// @nodoc
class _$LoadMoreRideHistoryEventCopyWithImpl<$Res>
    implements $LoadMoreRideHistoryEventCopyWith<$Res> {
  _$LoadMoreRideHistoryEventCopyWithImpl(this._self, this._then);

  final LoadMoreRideHistoryEvent _self;
  final $Res Function(LoadMoreRideHistoryEvent) _then;

  /// Create a copy of RideHistoryEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? passengerId = null}) {
    return _then(
      LoadMoreRideHistoryEvent(
        passengerId: null == passengerId
            ? _self.passengerId
            : passengerId // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class ChangeRideHistoryFilterEvent implements RideHistoryEvent {
  const ChangeRideHistoryFilterEvent({
    required this.passengerId,
    required this.filter,
  });

  final String passengerId;
  final RideHistoryFilter filter;

  /// Create a copy of RideHistoryEvent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ChangeRideHistoryFilterEventCopyWith<ChangeRideHistoryFilterEvent>
  get copyWith =>
      _$ChangeRideHistoryFilterEventCopyWithImpl<ChangeRideHistoryFilterEvent>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ChangeRideHistoryFilterEvent &&
            (identical(other.passengerId, passengerId) ||
                other.passengerId == passengerId) &&
            (identical(other.filter, filter) || other.filter == filter));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, passengerId, filter);
  }

  @override
  String toString() {
    return 'RideHistoryEvent.changeFilter(passengerId: $passengerId, filter: $filter)';
  }
}

/// @nodoc
abstract mixin class $ChangeRideHistoryFilterEventCopyWith<$Res>
    implements $RideHistoryEventCopyWith<$Res> {
  factory $ChangeRideHistoryFilterEventCopyWith(
    ChangeRideHistoryFilterEvent value,
    $Res Function(ChangeRideHistoryFilterEvent) _then,
  ) = _$ChangeRideHistoryFilterEventCopyWithImpl;
  @useResult
  $Res call({String passengerId, RideHistoryFilter filter});
}

/// @nodoc
class _$ChangeRideHistoryFilterEventCopyWithImpl<$Res>
    implements $ChangeRideHistoryFilterEventCopyWith<$Res> {
  _$ChangeRideHistoryFilterEventCopyWithImpl(this._self, this._then);

  final ChangeRideHistoryFilterEvent _self;
  final $Res Function(ChangeRideHistoryFilterEvent) _then;

  /// Create a copy of RideHistoryEvent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? passengerId = null, Object? filter = null}) {
    return _then(
      ChangeRideHistoryFilterEvent(
        passengerId: null == passengerId
            ? _self.passengerId
            : passengerId // ignore: cast_nullable_to_non_nullable
                  as String,
        filter: null == filter
            ? _self.filter
            : filter // ignore: cast_nullable_to_non_nullable
                  as RideHistoryFilter,
      ),
    );
  }
}

/// @nodoc

class _RideHistorySessionChanged implements RideHistoryEvent {
  const _RideHistorySessionChanged();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RideHistorySessionChanged);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'RideHistoryEvent._sessionChanged()';
  }
}

/// @nodoc
mixin _$RideHistoryState {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is RideHistoryState);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'RideHistoryState()';
  }
}

/// @nodoc
class $RideHistoryStateCopyWith<$Res> {
  $RideHistoryStateCopyWith(
    RideHistoryState _,
    $Res Function(RideHistoryState) __,
  );
}

/// @nodoc

class RideHistoryInitial implements RideHistoryState {
  const RideHistoryInitial();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is RideHistoryInitial);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'RideHistoryState.initial()';
  }
}

/// @nodoc

class RideHistoryLoading implements RideHistoryState {
  const RideHistoryLoading({this.existingRideCount = 0});

  @JsonKey()
  final int existingRideCount;

  /// Create a copy of RideHistoryState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideHistoryLoadingCopyWith<RideHistoryLoading> get copyWith =>
      _$RideHistoryLoadingCopyWithImpl<RideHistoryLoading>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideHistoryLoading &&
            (identical(other.existingRideCount, existingRideCount) ||
                other.existingRideCount == existingRideCount));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, existingRideCount);
  }

  @override
  String toString() {
    return 'RideHistoryState.loading(existingRideCount: $existingRideCount)';
  }
}

/// @nodoc
abstract mixin class $RideHistoryLoadingCopyWith<$Res>
    implements $RideHistoryStateCopyWith<$Res> {
  factory $RideHistoryLoadingCopyWith(
    RideHistoryLoading value,
    $Res Function(RideHistoryLoading) _then,
  ) = _$RideHistoryLoadingCopyWithImpl;
  @useResult
  $Res call({int existingRideCount});
}

/// @nodoc
class _$RideHistoryLoadingCopyWithImpl<$Res>
    implements $RideHistoryLoadingCopyWith<$Res> {
  _$RideHistoryLoadingCopyWithImpl(this._self, this._then);

  final RideHistoryLoading _self;
  final $Res Function(RideHistoryLoading) _then;

  /// Create a copy of RideHistoryState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? existingRideCount = null}) {
    return _then(
      RideHistoryLoading(
        existingRideCount: null == existingRideCount
            ? _self.existingRideCount
            : existingRideCount // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class RideHistoryLoaded implements RideHistoryState {
  const RideHistoryLoaded({
    required List<RideHistory> past,
    required List<RideHistory> upcoming,
    this.hasMore = false,
    this.nextOffset,
    this.nextCursor,
    this.isLoadingMore = false,
    this.loadMoreError,
    this.weeklyFareAmount = 0,
    this.weeklyRideCount = 0,
    this.filter = RideHistoryFilter.all,
    this.isFiltering = false,
  }) : _past = past,
       _upcoming = upcoming;

  final List<RideHistory> _past;
  List<RideHistory> get past {
    if (_past is EqualUnmodifiableListView) return _past;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_past);
  }

  final List<RideHistory> _upcoming;
  List<RideHistory> get upcoming {
    if (_upcoming is EqualUnmodifiableListView) return _upcoming;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_upcoming);
  }

  @JsonKey()
  final bool hasMore;
  final int? nextOffset;
  final String? nextCursor;
  @JsonKey()
  final bool isLoadingMore;
  final String? loadMoreError;
  @JsonKey()
  final int? weeklyFareAmount;
  @JsonKey()
  final int? weeklyRideCount;
  @JsonKey()
  final RideHistoryFilter filter;
  @JsonKey()
  final bool isFiltering;

  /// Create a copy of RideHistoryState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideHistoryLoadedCopyWith<RideHistoryLoaded> get copyWith =>
      _$RideHistoryLoadedCopyWithImpl<RideHistoryLoaded>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideHistoryLoaded &&
            const DeepCollectionEquality().equals(other.past, _past) &&
            const DeepCollectionEquality().equals(other.upcoming, _upcoming) &&
            (identical(other.hasMore, hasMore) || other.hasMore == hasMore) &&
            (identical(other.nextOffset, nextOffset) ||
                other.nextOffset == nextOffset) &&
            (identical(other.nextCursor, nextCursor) ||
                other.nextCursor == nextCursor) &&
            (identical(other.isLoadingMore, isLoadingMore) ||
                other.isLoadingMore == isLoadingMore) &&
            (identical(other.loadMoreError, loadMoreError) ||
                other.loadMoreError == loadMoreError) &&
            (identical(other.weeklyFareAmount, weeklyFareAmount) ||
                other.weeklyFareAmount == weeklyFareAmount) &&
            (identical(other.weeklyRideCount, weeklyRideCount) ||
                other.weeklyRideCount == weeklyRideCount) &&
            (identical(other.filter, filter) || other.filter == filter) &&
            (identical(other.isFiltering, isFiltering) ||
                other.isFiltering == isFiltering));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_past),
      const DeepCollectionEquality().hash(_upcoming),
      hasMore,
      nextOffset,
      nextCursor,
      isLoadingMore,
      loadMoreError,
      weeklyFareAmount,
      weeklyRideCount,
      filter,
      isFiltering,
    );
  }

  @override
  String toString() {
    return 'RideHistoryState.loaded(past: $past, upcoming: $upcoming, hasMore: $hasMore, nextOffset: $nextOffset, nextCursor: $nextCursor, isLoadingMore: $isLoadingMore, loadMoreError: $loadMoreError, weeklyFareAmount: $weeklyFareAmount, weeklyRideCount: $weeklyRideCount, filter: $filter, isFiltering: $isFiltering)';
  }
}

/// @nodoc
abstract mixin class $RideHistoryLoadedCopyWith<$Res>
    implements $RideHistoryStateCopyWith<$Res> {
  factory $RideHistoryLoadedCopyWith(
    RideHistoryLoaded value,
    $Res Function(RideHistoryLoaded) _then,
  ) = _$RideHistoryLoadedCopyWithImpl;
  @useResult
  $Res call({
    List<RideHistory> past,
    List<RideHistory> upcoming,
    bool hasMore,
    int? nextOffset,
    String? nextCursor,
    bool isLoadingMore,
    String? loadMoreError,
    int? weeklyFareAmount,
    int? weeklyRideCount,
    RideHistoryFilter filter,
    bool isFiltering,
  });
}

/// @nodoc
class _$RideHistoryLoadedCopyWithImpl<$Res>
    implements $RideHistoryLoadedCopyWith<$Res> {
  _$RideHistoryLoadedCopyWithImpl(this._self, this._then);

  final RideHistoryLoaded _self;
  final $Res Function(RideHistoryLoaded) _then;

  /// Create a copy of RideHistoryState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? past = null,
    Object? upcoming = null,
    Object? hasMore = null,
    Object? nextOffset = freezed,
    Object? nextCursor = freezed,
    Object? isLoadingMore = null,
    Object? loadMoreError = freezed,
    Object? weeklyFareAmount = freezed,
    Object? weeklyRideCount = freezed,
    Object? filter = null,
    Object? isFiltering = null,
  }) {
    return _then(
      RideHistoryLoaded(
        past: null == past
            ? _self._past
            : past // ignore: cast_nullable_to_non_nullable
                  as List<RideHistory>,
        upcoming: null == upcoming
            ? _self._upcoming
            : upcoming // ignore: cast_nullable_to_non_nullable
                  as List<RideHistory>,
        hasMore: null == hasMore
            ? _self.hasMore
            : hasMore // ignore: cast_nullable_to_non_nullable
                  as bool,
        nextOffset: freezed == nextOffset
            ? _self.nextOffset
            : nextOffset // ignore: cast_nullable_to_non_nullable
                  as int?,
        nextCursor: freezed == nextCursor
            ? _self.nextCursor
            : nextCursor // ignore: cast_nullable_to_non_nullable
                  as String?,
        isLoadingMore: null == isLoadingMore
            ? _self.isLoadingMore
            : isLoadingMore // ignore: cast_nullable_to_non_nullable
                  as bool,
        loadMoreError: freezed == loadMoreError
            ? _self.loadMoreError
            : loadMoreError // ignore: cast_nullable_to_non_nullable
                  as String?,
        weeklyFareAmount: freezed == weeklyFareAmount
            ? _self.weeklyFareAmount
            : weeklyFareAmount // ignore: cast_nullable_to_non_nullable
                  as int?,
        weeklyRideCount: freezed == weeklyRideCount
            ? _self.weeklyRideCount
            : weeklyRideCount // ignore: cast_nullable_to_non_nullable
                  as int?,
        filter: null == filter
            ? _self.filter
            : filter // ignore: cast_nullable_to_non_nullable
                  as RideHistoryFilter,
        isFiltering: null == isFiltering
            ? _self.isFiltering
            : isFiltering // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

class RideHistoryError implements RideHistoryState {
  const RideHistoryError({
    required this.message,
    this.failureKind = RideHistoryFailureKind.other,
    this.retryAutomatically = false,
  });

  final String message;
  @JsonKey()
  final RideHistoryFailureKind failureKind;
  @JsonKey()
  final bool retryAutomatically;

  /// Create a copy of RideHistoryState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideHistoryErrorCopyWith<RideHistoryError> get copyWith =>
      _$RideHistoryErrorCopyWithImpl<RideHistoryError>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideHistoryError &&
            (identical(other.message, message) || other.message == message) &&
            (identical(other.failureKind, failureKind) ||
                other.failureKind == failureKind) &&
            (identical(other.retryAutomatically, retryAutomatically) ||
                other.retryAutomatically == retryAutomatically));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, message, failureKind, retryAutomatically);
  }

  @override
  String toString() {
    return 'RideHistoryState.error(message: $message, failureKind: $failureKind, retryAutomatically: $retryAutomatically)';
  }
}

/// @nodoc
abstract mixin class $RideHistoryErrorCopyWith<$Res>
    implements $RideHistoryStateCopyWith<$Res> {
  factory $RideHistoryErrorCopyWith(
    RideHistoryError value,
    $Res Function(RideHistoryError) _then,
  ) = _$RideHistoryErrorCopyWithImpl;
  @useResult
  $Res call({
    String message,
    RideHistoryFailureKind failureKind,
    bool retryAutomatically,
  });
}

/// @nodoc
class _$RideHistoryErrorCopyWithImpl<$Res>
    implements $RideHistoryErrorCopyWith<$Res> {
  _$RideHistoryErrorCopyWithImpl(this._self, this._then);

  final RideHistoryError _self;
  final $Res Function(RideHistoryError) _then;

  /// Create a copy of RideHistoryState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? message = null,
    Object? failureKind = null,
    Object? retryAutomatically = null,
  }) {
    return _then(
      RideHistoryError(
        message: null == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
        failureKind: null == failureKind
            ? _self.failureKind
            : failureKind // ignore: cast_nullable_to_non_nullable
                  as RideHistoryFailureKind,
        retryAutomatically: null == retryAutomatically
            ? _self.retryAutomatically
            : retryAutomatically // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}
