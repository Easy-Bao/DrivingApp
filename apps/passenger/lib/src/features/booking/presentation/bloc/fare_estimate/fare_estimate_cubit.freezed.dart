// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'fare_estimate_cubit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$FareEstimateState {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is FareEstimateState);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'FareEstimateState()';
  }
}

/// @nodoc
class $FareEstimateStateCopyWith<$Res> {
  $FareEstimateStateCopyWith(
    FareEstimateState _,
    $Res Function(FareEstimateState) __,
  );
}

/// @nodoc

class FareEstimateInitial implements FareEstimateState {
  const FareEstimateInitial();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is FareEstimateInitial);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'FareEstimateState.initial()';
  }
}

/// @nodoc

class FareEstimateLoading implements FareEstimateState {
  const FareEstimateLoading();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is FareEstimateLoading);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'FareEstimateState.loading()';
  }
}

/// @nodoc

class FareEstimateLoaded implements FareEstimateState {
  const FareEstimateLoaded(this.value);

  final FareEstimate value;

  /// Create a copy of FareEstimateState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $FareEstimateLoadedCopyWith<FareEstimateLoaded> get copyWith =>
      _$FareEstimateLoadedCopyWithImpl<FareEstimateLoaded>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is FareEstimateLoaded &&
            (identical(other.value, value) || other.value == value));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, value);
  }

  @override
  String toString() {
    return 'FareEstimateState.loaded(value: $value)';
  }
}

/// @nodoc
abstract mixin class $FareEstimateLoadedCopyWith<$Res>
    implements $FareEstimateStateCopyWith<$Res> {
  factory $FareEstimateLoadedCopyWith(
    FareEstimateLoaded value,
    $Res Function(FareEstimateLoaded) _then,
  ) = _$FareEstimateLoadedCopyWithImpl;
  @useResult
  $Res call({FareEstimate value});

  $FareEstimateCopyWith<$Res> get value;
}

/// @nodoc
class _$FareEstimateLoadedCopyWithImpl<$Res>
    implements $FareEstimateLoadedCopyWith<$Res> {
  _$FareEstimateLoadedCopyWithImpl(this._self, this._then);

  final FareEstimateLoaded _self;
  final $Res Function(FareEstimateLoaded) _then;

  /// Create a copy of FareEstimateState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? value = null}) {
    return _then(
      FareEstimateLoaded(
        null == value
            ? _self.value
            : value // ignore: cast_nullable_to_non_nullable
                  as FareEstimate,
      ),
    );
  }

  /// Create a copy of FareEstimateState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $FareEstimateCopyWith<$Res> get value {
    return $FareEstimateCopyWith<$Res>(_self.value, (value) {
      return _then(_self.copyWith(value: value));
    });
  }
}

/// @nodoc

class FareEstimateFailure implements FareEstimateState {
  const FareEstimateFailure(this.message);

  final String message;

  /// Create a copy of FareEstimateState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $FareEstimateFailureCopyWith<FareEstimateFailure> get copyWith =>
      _$FareEstimateFailureCopyWithImpl<FareEstimateFailure>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is FareEstimateFailure &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, message);
  }

  @override
  String toString() {
    return 'FareEstimateState.failure(message: $message)';
  }
}

/// @nodoc
abstract mixin class $FareEstimateFailureCopyWith<$Res>
    implements $FareEstimateStateCopyWith<$Res> {
  factory $FareEstimateFailureCopyWith(
    FareEstimateFailure value,
    $Res Function(FareEstimateFailure) _then,
  ) = _$FareEstimateFailureCopyWithImpl;
  @useResult
  $Res call({String message});
}

/// @nodoc
class _$FareEstimateFailureCopyWithImpl<$Res>
    implements $FareEstimateFailureCopyWith<$Res> {
  _$FareEstimateFailureCopyWithImpl(this._self, this._then);

  final FareEstimateFailure _self;
  final $Res Function(FareEstimateFailure) _then;

  /// Create a copy of FareEstimateState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? message = null}) {
    return _then(
      FareEstimateFailure(
        null == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}
