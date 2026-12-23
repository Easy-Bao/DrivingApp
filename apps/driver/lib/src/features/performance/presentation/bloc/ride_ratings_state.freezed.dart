// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ride_ratings_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RideRatingsState {
  List<DriverReview> get ratings;
  bool get isLoading;
  String? get nextCursor;
  String? get errorMessage;

  /// Create a copy of RideRatingsState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideRatingsStateCopyWith<RideRatingsState> get copyWith =>
      _$RideRatingsStateCopyWithImpl<RideRatingsState>(
        this as RideRatingsState,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as RideRatingsState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideRatingsState &&
            const DeepCollectionEquality().equals(
              other.ratings,
              _this.ratings,
            ) &&
            (identical(other.isLoading, _this.isLoading) ||
                other.isLoading == _this.isLoading) &&
            (identical(other.nextCursor, _this.nextCursor) ||
                other.nextCursor == _this.nextCursor) &&
            (identical(other.errorMessage, _this.errorMessage) ||
                other.errorMessage == _this.errorMessage));
  }

  @override
  int get hashCode {
    final _this = this as RideRatingsState;
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_this.ratings),
      _this.isLoading,
      _this.nextCursor,
      _this.errorMessage,
    );
  }

  @override
  String toString() {
    final _this = this as RideRatingsState;
    return 'RideRatingsState(ratings: ${_this.ratings}, isLoading: ${_this.isLoading}, nextCursor: ${_this.nextCursor}, errorMessage: ${_this.errorMessage})';
  }
}

/// @nodoc
abstract mixin class $RideRatingsStateCopyWith<$Res> {
  factory $RideRatingsStateCopyWith(
    RideRatingsState value,
    $Res Function(RideRatingsState) _then,
  ) = _$RideRatingsStateCopyWithImpl;
  @useResult
  $Res call({
    List<DriverReview> ratings,
    bool isLoading,
    String? nextCursor,
    String? errorMessage,
  });
}

/// @nodoc
class _$RideRatingsStateCopyWithImpl<$Res>
    implements $RideRatingsStateCopyWith<$Res> {
  _$RideRatingsStateCopyWithImpl(this._self, this._then);

  final RideRatingsState _self;
  final $Res Function(RideRatingsState) _then;

  /// Create a copy of RideRatingsState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? ratings = null,
    Object? isLoading = null,
    Object? nextCursor = freezed,
    Object? errorMessage = freezed,
  }) {
    return _then(
      RideRatingsState(
        ratings: null == ratings
            ? _self.ratings
            : ratings // ignore: cast_nullable_to_non_nullable
                  as List<DriverReview>,
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        nextCursor: freezed == nextCursor
            ? _self.nextCursor
            : nextCursor // ignore: cast_nullable_to_non_nullable
                  as String?,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _RideRatingsState extends RideRatingsState {
  const _RideRatingsState({
    List<DriverReview> ratings = const <DriverReview>[],
    this.isLoading = false,
    this.nextCursor,
    this.errorMessage,
  }) : _ratings = ratings,
       super._();

  final List<DriverReview> _ratings;
  @override
  @JsonKey()
  List<DriverReview> get ratings {
    if (_ratings is EqualUnmodifiableListView) return _ratings;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_ratings);
  }

  @override
  @JsonKey()
  final bool isLoading;
  @override
  final String? nextCursor;
  @override
  final String? errorMessage;

  /// Create a copy of RideRatingsState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RideRatingsStateCopyWith<_RideRatingsState> get copyWith =>
      __$RideRatingsStateCopyWithImpl<_RideRatingsState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RideRatingsState &&
            const DeepCollectionEquality().equals(other.ratings, _ratings) &&
            (identical(other.isLoading, isLoading) ||
                other.isLoading == isLoading) &&
            (identical(other.nextCursor, nextCursor) ||
                other.nextCursor == nextCursor) &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_ratings),
      isLoading,
      nextCursor,
      errorMessage,
    );
  }

  @override
  String toString() {
    return 'RideRatingsState(ratings: $ratings, isLoading: $isLoading, nextCursor: $nextCursor, errorMessage: $errorMessage)';
  }
}

/// @nodoc
abstract mixin class _$RideRatingsStateCopyWith<$Res>
    implements $RideRatingsStateCopyWith<$Res> {
  factory _$RideRatingsStateCopyWith(
    _RideRatingsState value,
    $Res Function(_RideRatingsState) _then,
  ) = __$RideRatingsStateCopyWithImpl;
  @override
  @useResult
  $Res call({
    List<DriverReview> ratings,
    bool isLoading,
    String? nextCursor,
    String? errorMessage,
  });
}

/// @nodoc
class __$RideRatingsStateCopyWithImpl<$Res>
    implements _$RideRatingsStateCopyWith<$Res> {
  __$RideRatingsStateCopyWithImpl(this._self, this._then);

  final _RideRatingsState _self;
  final $Res Function(_RideRatingsState) _then;

  /// Create a copy of RideRatingsState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? ratings = null,
    Object? isLoading = null,
    Object? nextCursor = freezed,
    Object? errorMessage = freezed,
  }) {
    return _then(
      _RideRatingsState(
        ratings: null == ratings
            ? _self._ratings
            : ratings // ignore: cast_nullable_to_non_nullable
                  as List<DriverReview>,
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        nextCursor: freezed == nextCursor
            ? _self.nextCursor
            : nextCursor // ignore: cast_nullable_to_non_nullable
                  as String?,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}
