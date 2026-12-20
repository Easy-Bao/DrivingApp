// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'location_access_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$LocationAccessViewState {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is LocationAccessViewState);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'LocationAccessViewState()';
  }
}

/// @nodoc
class $LocationAccessViewStateCopyWith<$Res> {
  $LocationAccessViewStateCopyWith(
    LocationAccessViewState _,
    $Res Function(LocationAccessViewState) __,
  );
}

/// @nodoc

class LocationAccessChecking implements LocationAccessViewState {
  const LocationAccessChecking();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is LocationAccessChecking);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'LocationAccessViewState.checking()';
  }
}

/// @nodoc

class LocationAccessReady implements LocationAccessViewState {
  const LocationAccessReady();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is LocationAccessReady);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'LocationAccessViewState.ready()';
  }
}

/// @nodoc

class LocationAccessUnavailable implements LocationAccessViewState {
  const LocationAccessUnavailable({required this.accessState, this.message});

  final LocationAccessState accessState;
  final String? message;

  /// Create a copy of LocationAccessViewState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $LocationAccessUnavailableCopyWith<LocationAccessUnavailable> get copyWith =>
      _$LocationAccessUnavailableCopyWithImpl<LocationAccessUnavailable>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is LocationAccessUnavailable &&
            (identical(other.accessState, accessState) ||
                other.accessState == accessState) &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, accessState, message);
  }

  @override
  String toString() {
    return 'LocationAccessViewState.unavailable(accessState: $accessState, message: $message)';
  }
}

/// @nodoc
abstract mixin class $LocationAccessUnavailableCopyWith<$Res>
    implements $LocationAccessViewStateCopyWith<$Res> {
  factory $LocationAccessUnavailableCopyWith(
    LocationAccessUnavailable value,
    $Res Function(LocationAccessUnavailable) _then,
  ) = _$LocationAccessUnavailableCopyWithImpl;
  @useResult
  $Res call({LocationAccessState accessState, String? message});
}

/// @nodoc
class _$LocationAccessUnavailableCopyWithImpl<$Res>
    implements $LocationAccessUnavailableCopyWith<$Res> {
  _$LocationAccessUnavailableCopyWithImpl(this._self, this._then);

  final LocationAccessUnavailable _self;
  final $Res Function(LocationAccessUnavailable) _then;

  /// Create a copy of LocationAccessViewState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? accessState = null, Object? message = freezed}) {
    return _then(
      LocationAccessUnavailable(
        accessState: null == accessState
            ? _self.accessState
            : accessState // ignore: cast_nullable_to_non_nullable
                  as LocationAccessState,
        message: freezed == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}
