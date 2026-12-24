// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bid_session_trip.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BidSessionTrip {
  double get fare;
  Place get destination;
  String get distance;
  String get duration;
  String? get pickupAddress;
  String get passengerNote;
  FareDiscount get fareDiscount;
  int get passengerCount;

  /// Create a copy of BidSessionTrip
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $BidSessionTripCopyWith<BidSessionTrip> get copyWith =>
      _$BidSessionTripCopyWithImpl<BidSessionTrip>(
        this as BidSessionTrip,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as BidSessionTrip;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is BidSessionTrip &&
            (identical(other.fare, _this.fare) || other.fare == _this.fare) &&
            (identical(other.destination, _this.destination) ||
                other.destination == _this.destination) &&
            (identical(other.distance, _this.distance) ||
                other.distance == _this.distance) &&
            (identical(other.duration, _this.duration) ||
                other.duration == _this.duration) &&
            (identical(other.pickupAddress, _this.pickupAddress) ||
                other.pickupAddress == _this.pickupAddress) &&
            (identical(other.passengerNote, _this.passengerNote) ||
                other.passengerNote == _this.passengerNote) &&
            (identical(other.fareDiscount, _this.fareDiscount) ||
                other.fareDiscount == _this.fareDiscount) &&
            (identical(other.passengerCount, _this.passengerCount) ||
                other.passengerCount == _this.passengerCount));
  }

  @override
  int get hashCode {
    final _this = this as BidSessionTrip;
    return Object.hash(
      runtimeType,
      _this.fare,
      _this.destination,
      _this.distance,
      _this.duration,
      _this.pickupAddress,
      _this.passengerNote,
      _this.fareDiscount,
      _this.passengerCount,
    );
  }

  @override
  String toString() {
    final _this = this as BidSessionTrip;
    return 'BidSessionTrip(fare: ${_this.fare}, destination: ${_this.destination}, distance: ${_this.distance}, duration: ${_this.duration}, pickupAddress: ${_this.pickupAddress}, passengerNote: ${_this.passengerNote}, fareDiscount: ${_this.fareDiscount}, passengerCount: ${_this.passengerCount})';
  }
}

/// @nodoc
abstract mixin class $BidSessionTripCopyWith<$Res> {
  factory $BidSessionTripCopyWith(
    BidSessionTrip value,
    $Res Function(BidSessionTrip) _then,
  ) = _$BidSessionTripCopyWithImpl;
  @useResult
  $Res call({
    double fare,
    Place destination,
    String distance,
    String duration,
    String? pickupAddress,
    String passengerNote,
    FareDiscount fareDiscount,
    int passengerCount,
  });

  $PlaceCopyWith<$Res> get destination;
}

/// @nodoc
class _$BidSessionTripCopyWithImpl<$Res>
    implements $BidSessionTripCopyWith<$Res> {
  _$BidSessionTripCopyWithImpl(this._self, this._then);

  final BidSessionTrip _self;
  final $Res Function(BidSessionTrip) _then;

  /// Create a copy of BidSessionTrip
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? fare = null,
    Object? destination = null,
    Object? distance = null,
    Object? duration = null,
    Object? pickupAddress = freezed,
    Object? passengerNote = null,
    Object? fareDiscount = null,
    Object? passengerCount = null,
  }) {
    return _then(
      BidSessionTrip(
        fare: null == fare
            ? _self.fare
            : fare // ignore: cast_nullable_to_non_nullable
                  as double,
        destination: null == destination
            ? _self.destination
            : destination // ignore: cast_nullable_to_non_nullable
                  as Place,
        distance: null == distance
            ? _self.distance
            : distance // ignore: cast_nullable_to_non_nullable
                  as String,
        duration: null == duration
            ? _self.duration
            : duration // ignore: cast_nullable_to_non_nullable
                  as String,
        pickupAddress: freezed == pickupAddress
            ? _self.pickupAddress
            : pickupAddress // ignore: cast_nullable_to_non_nullable
                  as String?,
        passengerNote: null == passengerNote
            ? _self.passengerNote
            : passengerNote // ignore: cast_nullable_to_non_nullable
                  as String,
        fareDiscount: null == fareDiscount
            ? _self.fareDiscount
            : fareDiscount // ignore: cast_nullable_to_non_nullable
                  as FareDiscount,
        passengerCount: null == passengerCount
            ? _self.passengerCount
            : passengerCount // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }

  /// Create a copy of BidSessionTrip
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $PlaceCopyWith<$Res> get destination {
    return $PlaceCopyWith<$Res>(_self.destination, (value) {
      return _then(_self.copyWith(destination: value));
    });
  }
}

/// @nodoc

class _BidSessionTrip implements BidSessionTrip {
  const _BidSessionTrip({
    required this.fare,
    required this.destination,
    required this.distance,
    required this.duration,
    this.pickupAddress,
    this.passengerNote = '',
    this.fareDiscount = FareDiscount.none,
    this.passengerCount = 1,
  });

  @override
  final double fare;
  @override
  final Place destination;
  @override
  final String distance;
  @override
  final String duration;
  @override
  final String? pickupAddress;
  @override
  @JsonKey()
  final String passengerNote;
  @override
  @JsonKey()
  final FareDiscount fareDiscount;
  @override
  @JsonKey()
  final int passengerCount;

  /// Create a copy of BidSessionTrip
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$BidSessionTripCopyWith<_BidSessionTrip> get copyWith =>
      __$BidSessionTripCopyWithImpl<_BidSessionTrip>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _BidSessionTrip &&
            (identical(other.fare, fare) || other.fare == fare) &&
            (identical(other.destination, destination) ||
                other.destination == destination) &&
            (identical(other.distance, distance) ||
                other.distance == distance) &&
            (identical(other.duration, duration) ||
                other.duration == duration) &&
            (identical(other.pickupAddress, pickupAddress) ||
                other.pickupAddress == pickupAddress) &&
            (identical(other.passengerNote, passengerNote) ||
                other.passengerNote == passengerNote) &&
            (identical(other.fareDiscount, fareDiscount) ||
                other.fareDiscount == fareDiscount) &&
            (identical(other.passengerCount, passengerCount) ||
                other.passengerCount == passengerCount));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      fare,
      destination,
      distance,
      duration,
      pickupAddress,
      passengerNote,
      fareDiscount,
      passengerCount,
    );
  }

  @override
  String toString() {
    return 'BidSessionTrip(fare: $fare, destination: $destination, distance: $distance, duration: $duration, pickupAddress: $pickupAddress, passengerNote: $passengerNote, fareDiscount: $fareDiscount, passengerCount: $passengerCount)';
  }
}

/// @nodoc
abstract mixin class _$BidSessionTripCopyWith<$Res>
    implements $BidSessionTripCopyWith<$Res> {
  factory _$BidSessionTripCopyWith(
    _BidSessionTrip value,
    $Res Function(_BidSessionTrip) _then,
  ) = __$BidSessionTripCopyWithImpl;
  @override
  @useResult
  $Res call({
    double fare,
    Place destination,
    String distance,
    String duration,
    String? pickupAddress,
    String passengerNote,
    FareDiscount fareDiscount,
    int passengerCount,
  });

  @override
  $PlaceCopyWith<$Res> get destination;
}

/// @nodoc
class __$BidSessionTripCopyWithImpl<$Res>
    implements _$BidSessionTripCopyWith<$Res> {
  __$BidSessionTripCopyWithImpl(this._self, this._then);

  final _BidSessionTrip _self;
  final $Res Function(_BidSessionTrip) _then;

  /// Create a copy of BidSessionTrip
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? fare = null,
    Object? destination = null,
    Object? distance = null,
    Object? duration = null,
    Object? pickupAddress = freezed,
    Object? passengerNote = null,
    Object? fareDiscount = null,
    Object? passengerCount = null,
  }) {
    return _then(
      _BidSessionTrip(
        fare: null == fare
            ? _self.fare
            : fare // ignore: cast_nullable_to_non_nullable
                  as double,
        destination: null == destination
            ? _self.destination
            : destination // ignore: cast_nullable_to_non_nullable
                  as Place,
        distance: null == distance
            ? _self.distance
            : distance // ignore: cast_nullable_to_non_nullable
                  as String,
        duration: null == duration
            ? _self.duration
            : duration // ignore: cast_nullable_to_non_nullable
                  as String,
        pickupAddress: freezed == pickupAddress
            ? _self.pickupAddress
            : pickupAddress // ignore: cast_nullable_to_non_nullable
                  as String?,
        passengerNote: null == passengerNote
            ? _self.passengerNote
            : passengerNote // ignore: cast_nullable_to_non_nullable
                  as String,
        fareDiscount: null == fareDiscount
            ? _self.fareDiscount
            : fareDiscount // ignore: cast_nullable_to_non_nullable
                  as FareDiscount,
        passengerCount: null == passengerCount
            ? _self.passengerCount
            : passengerCount // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }

  /// Create a copy of BidSessionTrip
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $PlaceCopyWith<$Res> get destination {
    return $PlaceCopyWith<$Res>(_self.destination, (value) {
      return _then(_self.copyWith(destination: value));
    });
  }
}
