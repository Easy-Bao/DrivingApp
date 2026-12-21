// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'accepted_booking.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AcceptedBooking {
  String get rideId;
  int? get fareAmount;

  /// Create a copy of AcceptedBooking
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $AcceptedBookingCopyWith<AcceptedBooking> get copyWith =>
      _$AcceptedBookingCopyWithImpl<AcceptedBooking>(
        this as AcceptedBooking,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as AcceptedBooking;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is AcceptedBooking &&
            (identical(other.rideId, _this.rideId) ||
                other.rideId == _this.rideId) &&
            (identical(other.fareAmount, _this.fareAmount) ||
                other.fareAmount == _this.fareAmount));
  }

  @override
  int get hashCode {
    final _this = this as AcceptedBooking;
    return Object.hash(runtimeType, _this.rideId, _this.fareAmount);
  }

  @override
  String toString() {
    final _this = this as AcceptedBooking;
    return 'AcceptedBooking(rideId: ${_this.rideId}, fareAmount: ${_this.fareAmount})';
  }
}

/// @nodoc
abstract mixin class $AcceptedBookingCopyWith<$Res> {
  factory $AcceptedBookingCopyWith(
    AcceptedBooking value,
    $Res Function(AcceptedBooking) _then,
  ) = _$AcceptedBookingCopyWithImpl;
  @useResult
  $Res call({String rideId, int? fareAmount});
}

/// @nodoc
class _$AcceptedBookingCopyWithImpl<$Res>
    implements $AcceptedBookingCopyWith<$Res> {
  _$AcceptedBookingCopyWithImpl(this._self, this._then);

  final AcceptedBooking _self;
  final $Res Function(AcceptedBooking) _then;

  /// Create a copy of AcceptedBooking
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? rideId = null, Object? fareAmount = freezed}) {
    return _then(
      AcceptedBooking(
        rideId: null == rideId
            ? _self.rideId
            : rideId // ignore: cast_nullable_to_non_nullable
                  as String,
        fareAmount: freezed == fareAmount
            ? _self.fareAmount
            : fareAmount // ignore: cast_nullable_to_non_nullable
                  as int?,
      ),
    );
  }
}

/// @nodoc

class _AcceptedBooking implements AcceptedBooking {
  const _AcceptedBooking({required this.rideId, this.fareAmount});

  @override
  final String rideId;
  @override
  final int? fareAmount;

  /// Create a copy of AcceptedBooking
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$AcceptedBookingCopyWith<_AcceptedBooking> get copyWith =>
      __$AcceptedBookingCopyWithImpl<_AcceptedBooking>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _AcceptedBooking &&
            (identical(other.rideId, rideId) || other.rideId == rideId) &&
            (identical(other.fareAmount, fareAmount) ||
                other.fareAmount == fareAmount));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, rideId, fareAmount);
  }

  @override
  String toString() {
    return 'AcceptedBooking(rideId: $rideId, fareAmount: $fareAmount)';
  }
}

/// @nodoc
abstract mixin class _$AcceptedBookingCopyWith<$Res>
    implements $AcceptedBookingCopyWith<$Res> {
  factory _$AcceptedBookingCopyWith(
    _AcceptedBooking value,
    $Res Function(_AcceptedBooking) _then,
  ) = __$AcceptedBookingCopyWithImpl;
  @override
  @useResult
  $Res call({String rideId, int? fareAmount});
}

/// @nodoc
class __$AcceptedBookingCopyWithImpl<$Res>
    implements _$AcceptedBookingCopyWith<$Res> {
  __$AcceptedBookingCopyWithImpl(this._self, this._then);

  final _AcceptedBooking _self;
  final $Res Function(_AcceptedBooking) _then;

  /// Create a copy of AcceptedBooking
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? rideId = null, Object? fareAmount = freezed}) {
    return _then(
      _AcceptedBooking(
        rideId: null == rideId
            ? _self.rideId
            : rideId // ignore: cast_nullable_to_non_nullable
                  as String,
        fareAmount: freezed == fareAmount
            ? _self.fareAmount
            : fareAmount // ignore: cast_nullable_to_non_nullable
                  as int?,
      ),
    );
  }
}
