// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'result.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Result<T, F extends Failure> {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is Result<T, F>);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'Result<$T, $F>()';
  }
}

/// @nodoc
class $ResultCopyWith<T, F extends Failure, $Res> {
  $ResultCopyWith(Result<T, F> _, $Res Function(Result<T, F>) __);
}

/// @nodoc

class Ok<T, F extends Failure> extends Result<T, F> {
  const Ok(this.value) : super._();

  final T value;

  /// Create a copy of Result
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $OkCopyWith<T, F, Ok<T, F>> get copyWith =>
      _$OkCopyWithImpl<T, F, Ok<T, F>>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is Ok<T, F> &&
            const DeepCollectionEquality().equals(other.value, value));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, const DeepCollectionEquality().hash(value));
  }

  @override
  String toString() {
    return 'Result<$T, $F>.ok(value: $value)';
  }
}

/// @nodoc
abstract mixin class $OkCopyWith<T, F extends Failure, $Res>
    implements $ResultCopyWith<T, F, $Res> {
  factory $OkCopyWith(Ok<T, F> value, $Res Function(Ok<T, F>) _then) =
      _$OkCopyWithImpl;
  @useResult
  $Res call({T value});
}

/// @nodoc
class _$OkCopyWithImpl<T, F extends Failure, $Res>
    implements $OkCopyWith<T, F, $Res> {
  _$OkCopyWithImpl(this._self, this._then);

  final Ok<T, F> _self;
  final $Res Function(Ok<T, F>) _then;

  /// Create a copy of Result
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? value = freezed}) {
    return _then(
      Ok<T, F>(
        freezed == value
            ? _self.value
            : value // ignore: cast_nullable_to_non_nullable
                  as T,
      ),
    );
  }
}

/// @nodoc

class Err<T, F extends Failure> extends Result<T, F> {
  const Err(this.failure) : super._();

  final F failure;

  /// Create a copy of Result
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ErrCopyWith<T, F, Err<T, F>> get copyWith =>
      _$ErrCopyWithImpl<T, F, Err<T, F>>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is Err<T, F> &&
            const DeepCollectionEquality().equals(other.failure, failure));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(failure),
    );
  }

  @override
  String toString() {
    return 'Result<$T, $F>.err(failure: $failure)';
  }
}

/// @nodoc
abstract mixin class $ErrCopyWith<T, F extends Failure, $Res>
    implements $ResultCopyWith<T, F, $Res> {
  factory $ErrCopyWith(Err<T, F> value, $Res Function(Err<T, F>) _then) =
      _$ErrCopyWithImpl;
  @useResult
  $Res call({F failure});
}

/// @nodoc
class _$ErrCopyWithImpl<T, F extends Failure, $Res>
    implements $ErrCopyWith<T, F, $Res> {
  _$ErrCopyWithImpl(this._self, this._then);

  final Err<T, F> _self;
  final $Res Function(Err<T, F>) _then;

  /// Create a copy of Result
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? failure = null}) {
    return _then(
      Err<T, F>(
        null == failure
            ? _self.failure
            : failure // ignore: cast_nullable_to_non_nullable
                  as F,
      ),
    );
  }
}
