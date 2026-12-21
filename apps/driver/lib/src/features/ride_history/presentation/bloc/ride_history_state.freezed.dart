// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ride_history_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TripHistoryState {
  bool get isLoading;
  bool get isLoadingMore;
  bool get hasMore;
  int? get nextOffset;
  String? get nextCursor;
  String? get errorMessage;
  String? get loadMoreError;
  List<Map<String, dynamic>> get trips;
  DriverTripHistoryFilter get filter;

  /// Create a copy of TripHistoryState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $TripHistoryStateCopyWith<TripHistoryState> get copyWith =>
      _$TripHistoryStateCopyWithImpl<TripHistoryState>(
        this as TripHistoryState,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as TripHistoryState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is TripHistoryState &&
            (identical(other.isLoading, _this.isLoading) ||
                other.isLoading == _this.isLoading) &&
            (identical(other.isLoadingMore, _this.isLoadingMore) ||
                other.isLoadingMore == _this.isLoadingMore) &&
            (identical(other.hasMore, _this.hasMore) ||
                other.hasMore == _this.hasMore) &&
            (identical(other.nextOffset, _this.nextOffset) ||
                other.nextOffset == _this.nextOffset) &&
            (identical(other.nextCursor, _this.nextCursor) ||
                other.nextCursor == _this.nextCursor) &&
            (identical(other.errorMessage, _this.errorMessage) ||
                other.errorMessage == _this.errorMessage) &&
            (identical(other.loadMoreError, _this.loadMoreError) ||
                other.loadMoreError == _this.loadMoreError) &&
            const DeepCollectionEquality().equals(other.trips, _this.trips) &&
            (identical(other.filter, _this.filter) ||
                other.filter == _this.filter));
  }

  @override
  int get hashCode {
    final _this = this as TripHistoryState;
    return Object.hash(
      runtimeType,
      _this.isLoading,
      _this.isLoadingMore,
      _this.hasMore,
      _this.nextOffset,
      _this.nextCursor,
      _this.errorMessage,
      _this.loadMoreError,
      const DeepCollectionEquality().hash(_this.trips),
      _this.filter,
    );
  }

  @override
  String toString() {
    final _this = this as TripHistoryState;
    return 'TripHistoryState(isLoading: ${_this.isLoading}, isLoadingMore: ${_this.isLoadingMore}, hasMore: ${_this.hasMore}, nextOffset: ${_this.nextOffset}, nextCursor: ${_this.nextCursor}, errorMessage: ${_this.errorMessage}, loadMoreError: ${_this.loadMoreError}, trips: ${_this.trips}, filter: ${_this.filter})';
  }
}

/// @nodoc
abstract mixin class $TripHistoryStateCopyWith<$Res> {
  factory $TripHistoryStateCopyWith(
    TripHistoryState value,
    $Res Function(TripHistoryState) _then,
  ) = _$TripHistoryStateCopyWithImpl;
  @useResult
  $Res call({
    bool isLoading,
    bool isLoadingMore,
    bool hasMore,
    int? nextOffset,
    String? nextCursor,
    String? errorMessage,
    String? loadMoreError,
    List<Map<String, dynamic>> trips,
    DriverTripHistoryFilter filter,
  });
}

/// @nodoc
class _$TripHistoryStateCopyWithImpl<$Res>
    implements $TripHistoryStateCopyWith<$Res> {
  _$TripHistoryStateCopyWithImpl(this._self, this._then);

  final TripHistoryState _self;
  final $Res Function(TripHistoryState) _then;

  /// Create a copy of TripHistoryState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? isLoading = null,
    Object? isLoadingMore = null,
    Object? hasMore = null,
    Object? nextOffset = freezed,
    Object? nextCursor = freezed,
    Object? errorMessage = freezed,
    Object? loadMoreError = freezed,
    Object? trips = null,
    Object? filter = null,
  }) {
    return _then(
      TripHistoryState(
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        isLoadingMore: null == isLoadingMore
            ? _self.isLoadingMore
            : isLoadingMore // ignore: cast_nullable_to_non_nullable
                  as bool,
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
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        loadMoreError: freezed == loadMoreError
            ? _self.loadMoreError
            : loadMoreError // ignore: cast_nullable_to_non_nullable
                  as String?,
        trips: null == trips
            ? _self.trips
            : trips // ignore: cast_nullable_to_non_nullable
                  as List<Map<String, dynamic>>,
        filter: null == filter
            ? _self.filter
            : filter // ignore: cast_nullable_to_non_nullable
                  as DriverTripHistoryFilter,
      ),
    );
  }
}

/// @nodoc

class _TripHistoryState extends TripHistoryState {
  const _TripHistoryState({
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = false,
    this.nextOffset,
    this.nextCursor,
    this.errorMessage,
    this.loadMoreError,
    List<Map<String, dynamic>> trips = const <Map<String, dynamic>>[],
    this.filter = DriverTripHistoryFilter.all,
  }) : _trips = trips,
       super._();

  @override
  @JsonKey()
  final bool isLoading;
  @override
  @JsonKey()
  final bool isLoadingMore;
  @override
  @JsonKey()
  final bool hasMore;
  @override
  final int? nextOffset;
  @override
  final String? nextCursor;
  @override
  final String? errorMessage;
  @override
  final String? loadMoreError;
  final List<Map<String, dynamic>> _trips;
  @override
  @JsonKey()
  List<Map<String, dynamic>> get trips {
    if (_trips is EqualUnmodifiableListView) return _trips;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_trips);
  }

  @override
  @JsonKey()
  final DriverTripHistoryFilter filter;

  /// Create a copy of TripHistoryState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$TripHistoryStateCopyWith<_TripHistoryState> get copyWith =>
      __$TripHistoryStateCopyWithImpl<_TripHistoryState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _TripHistoryState &&
            (identical(other.isLoading, isLoading) ||
                other.isLoading == isLoading) &&
            (identical(other.isLoadingMore, isLoadingMore) ||
                other.isLoadingMore == isLoadingMore) &&
            (identical(other.hasMore, hasMore) || other.hasMore == hasMore) &&
            (identical(other.nextOffset, nextOffset) ||
                other.nextOffset == nextOffset) &&
            (identical(other.nextCursor, nextCursor) ||
                other.nextCursor == nextCursor) &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage) &&
            (identical(other.loadMoreError, loadMoreError) ||
                other.loadMoreError == loadMoreError) &&
            const DeepCollectionEquality().equals(other.trips, _trips) &&
            (identical(other.filter, filter) || other.filter == filter));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      isLoading,
      isLoadingMore,
      hasMore,
      nextOffset,
      nextCursor,
      errorMessage,
      loadMoreError,
      const DeepCollectionEquality().hash(_trips),
      filter,
    );
  }

  @override
  String toString() {
    return 'TripHistoryState(isLoading: $isLoading, isLoadingMore: $isLoadingMore, hasMore: $hasMore, nextOffset: $nextOffset, nextCursor: $nextCursor, errorMessage: $errorMessage, loadMoreError: $loadMoreError, trips: $trips, filter: $filter)';
  }
}

/// @nodoc
abstract mixin class _$TripHistoryStateCopyWith<$Res>
    implements $TripHistoryStateCopyWith<$Res> {
  factory _$TripHistoryStateCopyWith(
    _TripHistoryState value,
    $Res Function(_TripHistoryState) _then,
  ) = __$TripHistoryStateCopyWithImpl;
  @override
  @useResult
  $Res call({
    bool isLoading,
    bool isLoadingMore,
    bool hasMore,
    int? nextOffset,
    String? nextCursor,
    String? errorMessage,
    String? loadMoreError,
    List<Map<String, dynamic>> trips,
    DriverTripHistoryFilter filter,
  });
}

/// @nodoc
class __$TripHistoryStateCopyWithImpl<$Res>
    implements _$TripHistoryStateCopyWith<$Res> {
  __$TripHistoryStateCopyWithImpl(this._self, this._then);

  final _TripHistoryState _self;
  final $Res Function(_TripHistoryState) _then;

  /// Create a copy of TripHistoryState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? isLoading = null,
    Object? isLoadingMore = null,
    Object? hasMore = null,
    Object? nextOffset = freezed,
    Object? nextCursor = freezed,
    Object? errorMessage = freezed,
    Object? loadMoreError = freezed,
    Object? trips = null,
    Object? filter = null,
  }) {
    return _then(
      _TripHistoryState(
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        isLoadingMore: null == isLoadingMore
            ? _self.isLoadingMore
            : isLoadingMore // ignore: cast_nullable_to_non_nullable
                  as bool,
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
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        loadMoreError: freezed == loadMoreError
            ? _self.loadMoreError
            : loadMoreError // ignore: cast_nullable_to_non_nullable
                  as String?,
        trips: null == trips
            ? _self._trips
            : trips // ignore: cast_nullable_to_non_nullable
                  as List<Map<String, dynamic>>,
        filter: null == filter
            ? _self.filter
            : filter // ignore: cast_nullable_to_non_nullable
                  as DriverTripHistoryFilter,
      ),
    );
  }
}
