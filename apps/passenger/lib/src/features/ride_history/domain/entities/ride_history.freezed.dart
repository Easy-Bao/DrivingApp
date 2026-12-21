// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ride_history.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RideHistory {
  @JsonKey(fromJson: _text)
  String get id;
  @JsonKey(
    name: 'booking_reference',
    readValue: _readBookingReference,
    fromJson: _trimmedText,
  )
  String get bookingReference;
  @JsonKey(readValue: _readPickup, fromJson: _text)
  String get pickup;
  @JsonKey(readValue: _readDestination, fromJson: _text)
  String get destination;
  @JsonKey(readValue: _readPickupLat, fromJson: SafeParse.toDouble)
  double get pickupLat;
  @JsonKey(readValue: _readPickupLng, fromJson: SafeParse.toDouble)
  double get pickupLng;
  @JsonKey(readValue: _readDestLat, fromJson: SafeParse.toDouble)
  double get destLat;
  @JsonKey(readValue: _readDestLng, fromJson: SafeParse.toDouble)
  double get destLng;
  @JsonKey(readValue: _readDate, fromJson: _text)
  String get date;
  @JsonKey(readValue: _readRecordedAt, fromJson: _localTime)
  DateTime? get recordedAt;
  @JsonKey(readValue: _readPrice, fromJson: _text)
  String get price;
  @JsonKey(fromJson: _text)
  String get status;
  @JsonKey(readValue: _readDriverId, fromJson: _text)
  String get driverId;
  @JsonKey(readValue: _readDriverName, fromJson: _text)
  String get driverName;
  @JsonKey(readValue: _readVehiclePlate, fromJson: _text)
  String get vehiclePlate;
  @JsonKey(readValue: _readVehicleType, fromJson: _text)
  String get vehicleType;
  @JsonKey(readValue: _readDriverRating, fromJson: SafeParse.toNullableDouble)
  double? get driverRating;

  /// Create a copy of RideHistory
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideHistoryCopyWith<RideHistory> get copyWith =>
      _$RideHistoryCopyWithImpl<RideHistory>(this as RideHistory, _$identity);

  /// Serializes this RideHistory to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as RideHistory;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideHistory &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.bookingReference, _this.bookingReference) ||
                other.bookingReference == _this.bookingReference) &&
            (identical(other.pickup, _this.pickup) ||
                other.pickup == _this.pickup) &&
            (identical(other.destination, _this.destination) ||
                other.destination == _this.destination) &&
            (identical(other.pickupLat, _this.pickupLat) ||
                other.pickupLat == _this.pickupLat) &&
            (identical(other.pickupLng, _this.pickupLng) ||
                other.pickupLng == _this.pickupLng) &&
            (identical(other.destLat, _this.destLat) ||
                other.destLat == _this.destLat) &&
            (identical(other.destLng, _this.destLng) ||
                other.destLng == _this.destLng) &&
            (identical(other.date, _this.date) || other.date == _this.date) &&
            (identical(other.recordedAt, _this.recordedAt) ||
                other.recordedAt == _this.recordedAt) &&
            (identical(other.price, _this.price) ||
                other.price == _this.price) &&
            (identical(other.status, _this.status) ||
                other.status == _this.status) &&
            (identical(other.driverId, _this.driverId) ||
                other.driverId == _this.driverId) &&
            (identical(other.driverName, _this.driverName) ||
                other.driverName == _this.driverName) &&
            (identical(other.vehiclePlate, _this.vehiclePlate) ||
                other.vehiclePlate == _this.vehiclePlate) &&
            (identical(other.vehicleType, _this.vehicleType) ||
                other.vehicleType == _this.vehicleType) &&
            (identical(other.driverRating, _this.driverRating) ||
                other.driverRating == _this.driverRating));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as RideHistory;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.bookingReference,
      _this.pickup,
      _this.destination,
      _this.pickupLat,
      _this.pickupLng,
      _this.destLat,
      _this.destLng,
      _this.date,
      _this.recordedAt,
      _this.price,
      _this.status,
      _this.driverId,
      _this.driverName,
      _this.vehiclePlate,
      _this.vehicleType,
      _this.driverRating,
    );
  }

  @override
  String toString() {
    final _this = this as RideHistory;
    return 'RideHistory(id: ${_this.id}, bookingReference: ${_this.bookingReference}, pickup: ${_this.pickup}, destination: ${_this.destination}, pickupLat: ${_this.pickupLat}, pickupLng: ${_this.pickupLng}, destLat: ${_this.destLat}, destLng: ${_this.destLng}, date: ${_this.date}, recordedAt: ${_this.recordedAt}, price: ${_this.price}, status: ${_this.status}, driverId: ${_this.driverId}, driverName: ${_this.driverName}, vehiclePlate: ${_this.vehiclePlate}, vehicleType: ${_this.vehicleType}, driverRating: ${_this.driverRating})';
  }
}

/// @nodoc
abstract mixin class $RideHistoryCopyWith<$Res> {
  factory $RideHistoryCopyWith(
    RideHistory value,
    $Res Function(RideHistory) _then,
  ) = _$RideHistoryCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(fromJson: _text) String id,
    @JsonKey(
      name: 'booking_reference',
      readValue: _readBookingReference,
      fromJson: _trimmedText,
    )
    String bookingReference,
    @JsonKey(readValue: _readPickup, fromJson: _text) String pickup,
    @JsonKey(readValue: _readDestination, fromJson: _text) String destination,
    @JsonKey(readValue: _readPickupLat, fromJson: SafeParse.toDouble)
    double pickupLat,
    @JsonKey(readValue: _readPickupLng, fromJson: SafeParse.toDouble)
    double pickupLng,
    @JsonKey(readValue: _readDestLat, fromJson: SafeParse.toDouble)
    double destLat,
    @JsonKey(readValue: _readDestLng, fromJson: SafeParse.toDouble)
    double destLng,
    @JsonKey(readValue: _readDate, fromJson: _text) String date,
    @JsonKey(readValue: _readRecordedAt, fromJson: _localTime)
    DateTime? recordedAt,
    @JsonKey(readValue: _readPrice, fromJson: _text) String price,
    @JsonKey(fromJson: _text) String status,
    @JsonKey(readValue: _readDriverId, fromJson: _text) String driverId,
    @JsonKey(readValue: _readDriverName, fromJson: _text) String driverName,
    @JsonKey(readValue: _readVehiclePlate, fromJson: _text) String vehiclePlate,
    @JsonKey(readValue: _readVehicleType, fromJson: _text) String vehicleType,
    @JsonKey(readValue: _readDriverRating, fromJson: SafeParse.toNullableDouble)
    double? driverRating,
  });
}

/// @nodoc
class _$RideHistoryCopyWithImpl<$Res> implements $RideHistoryCopyWith<$Res> {
  _$RideHistoryCopyWithImpl(this._self, this._then);

  final RideHistory _self;
  final $Res Function(RideHistory) _then;

  /// Create a copy of RideHistory
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? bookingReference = null,
    Object? pickup = null,
    Object? destination = null,
    Object? pickupLat = null,
    Object? pickupLng = null,
    Object? destLat = null,
    Object? destLng = null,
    Object? date = null,
    Object? recordedAt = freezed,
    Object? price = null,
    Object? status = null,
    Object? driverId = null,
    Object? driverName = null,
    Object? vehiclePlate = null,
    Object? vehicleType = null,
    Object? driverRating = freezed,
  }) {
    return _then(
      RideHistory(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        bookingReference: null == bookingReference
            ? _self.bookingReference
            : bookingReference // ignore: cast_nullable_to_non_nullable
                  as String,
        pickup: null == pickup
            ? _self.pickup
            : pickup // ignore: cast_nullable_to_non_nullable
                  as String,
        destination: null == destination
            ? _self.destination
            : destination // ignore: cast_nullable_to_non_nullable
                  as String,
        pickupLat: null == pickupLat
            ? _self.pickupLat
            : pickupLat // ignore: cast_nullable_to_non_nullable
                  as double,
        pickupLng: null == pickupLng
            ? _self.pickupLng
            : pickupLng // ignore: cast_nullable_to_non_nullable
                  as double,
        destLat: null == destLat
            ? _self.destLat
            : destLat // ignore: cast_nullable_to_non_nullable
                  as double,
        destLng: null == destLng
            ? _self.destLng
            : destLng // ignore: cast_nullable_to_non_nullable
                  as double,
        date: null == date
            ? _self.date
            : date // ignore: cast_nullable_to_non_nullable
                  as String,
        recordedAt: freezed == recordedAt
            ? _self.recordedAt
            : recordedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        price: null == price
            ? _self.price
            : price // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        driverId: null == driverId
            ? _self.driverId
            : driverId // ignore: cast_nullable_to_non_nullable
                  as String,
        driverName: null == driverName
            ? _self.driverName
            : driverName // ignore: cast_nullable_to_non_nullable
                  as String,
        vehiclePlate: null == vehiclePlate
            ? _self.vehiclePlate
            : vehiclePlate // ignore: cast_nullable_to_non_nullable
                  as String,
        vehicleType: null == vehicleType
            ? _self.vehicleType
            : vehicleType // ignore: cast_nullable_to_non_nullable
                  as String,
        driverRating: freezed == driverRating
            ? _self.driverRating
            : driverRating // ignore: cast_nullable_to_non_nullable
                  as double?,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(createToJson: true)
class _RideHistory extends RideHistory {
  const _RideHistory({
    @JsonKey(fromJson: _text) required this.id,
    @JsonKey(
      name: 'booking_reference',
      readValue: _readBookingReference,
      fromJson: _trimmedText,
    )
    this.bookingReference = '',
    @JsonKey(readValue: _readPickup, fromJson: _text) required this.pickup,
    @JsonKey(readValue: _readDestination, fromJson: _text)
    required this.destination,
    @JsonKey(readValue: _readPickupLat, fromJson: SafeParse.toDouble)
    required this.pickupLat,
    @JsonKey(readValue: _readPickupLng, fromJson: SafeParse.toDouble)
    required this.pickupLng,
    @JsonKey(readValue: _readDestLat, fromJson: SafeParse.toDouble)
    required this.destLat,
    @JsonKey(readValue: _readDestLng, fromJson: SafeParse.toDouble)
    required this.destLng,
    @JsonKey(readValue: _readDate, fromJson: _text) required this.date,
    @JsonKey(readValue: _readRecordedAt, fromJson: _localTime) this.recordedAt,
    @JsonKey(readValue: _readPrice, fromJson: _text) required this.price,
    @JsonKey(fromJson: _text) required this.status,
    @JsonKey(readValue: _readDriverId, fromJson: _text) required this.driverId,
    @JsonKey(readValue: _readDriverName, fromJson: _text)
    required this.driverName,
    @JsonKey(readValue: _readVehiclePlate, fromJson: _text)
    required this.vehiclePlate,
    @JsonKey(readValue: _readVehicleType, fromJson: _text)
    required this.vehicleType,
    @JsonKey(readValue: _readDriverRating, fromJson: SafeParse.toNullableDouble)
    this.driverRating,
  }) : super._();
  factory _RideHistory.fromJson(Map<String, dynamic> json) =>
      _$RideHistoryFromJson(json);

  @override
  @JsonKey(fromJson: _text)
  final String id;
  @override
  @JsonKey(
    name: 'booking_reference',
    readValue: _readBookingReference,
    fromJson: _trimmedText,
  )
  final String bookingReference;
  @override
  @JsonKey(readValue: _readPickup, fromJson: _text)
  final String pickup;
  @override
  @JsonKey(readValue: _readDestination, fromJson: _text)
  final String destination;
  @override
  @JsonKey(readValue: _readPickupLat, fromJson: SafeParse.toDouble)
  final double pickupLat;
  @override
  @JsonKey(readValue: _readPickupLng, fromJson: SafeParse.toDouble)
  final double pickupLng;
  @override
  @JsonKey(readValue: _readDestLat, fromJson: SafeParse.toDouble)
  final double destLat;
  @override
  @JsonKey(readValue: _readDestLng, fromJson: SafeParse.toDouble)
  final double destLng;
  @override
  @JsonKey(readValue: _readDate, fromJson: _text)
  final String date;
  @override
  @JsonKey(readValue: _readRecordedAt, fromJson: _localTime)
  final DateTime? recordedAt;
  @override
  @JsonKey(readValue: _readPrice, fromJson: _text)
  final String price;
  @override
  @JsonKey(fromJson: _text)
  final String status;
  @override
  @JsonKey(readValue: _readDriverId, fromJson: _text)
  final String driverId;
  @override
  @JsonKey(readValue: _readDriverName, fromJson: _text)
  final String driverName;
  @override
  @JsonKey(readValue: _readVehiclePlate, fromJson: _text)
  final String vehiclePlate;
  @override
  @JsonKey(readValue: _readVehicleType, fromJson: _text)
  final String vehicleType;
  @override
  @JsonKey(readValue: _readDriverRating, fromJson: SafeParse.toNullableDouble)
  final double? driverRating;

  /// Create a copy of RideHistory
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RideHistoryCopyWith<_RideHistory> get copyWith =>
      __$RideHistoryCopyWithImpl<_RideHistory>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$RideHistoryToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RideHistory &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.bookingReference, bookingReference) ||
                other.bookingReference == bookingReference) &&
            (identical(other.pickup, pickup) || other.pickup == pickup) &&
            (identical(other.destination, destination) ||
                other.destination == destination) &&
            (identical(other.pickupLat, pickupLat) ||
                other.pickupLat == pickupLat) &&
            (identical(other.pickupLng, pickupLng) ||
                other.pickupLng == pickupLng) &&
            (identical(other.destLat, destLat) || other.destLat == destLat) &&
            (identical(other.destLng, destLng) || other.destLng == destLng) &&
            (identical(other.date, date) || other.date == date) &&
            (identical(other.recordedAt, recordedAt) ||
                other.recordedAt == recordedAt) &&
            (identical(other.price, price) || other.price == price) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.driverId, driverId) ||
                other.driverId == driverId) &&
            (identical(other.driverName, driverName) ||
                other.driverName == driverName) &&
            (identical(other.vehiclePlate, vehiclePlate) ||
                other.vehiclePlate == vehiclePlate) &&
            (identical(other.vehicleType, vehicleType) ||
                other.vehicleType == vehicleType) &&
            (identical(other.driverRating, driverRating) ||
                other.driverRating == driverRating));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      id,
      bookingReference,
      pickup,
      destination,
      pickupLat,
      pickupLng,
      destLat,
      destLng,
      date,
      recordedAt,
      price,
      status,
      driverId,
      driverName,
      vehiclePlate,
      vehicleType,
      driverRating,
    );
  }

  @override
  String toString() {
    return 'RideHistory(id: $id, bookingReference: $bookingReference, pickup: $pickup, destination: $destination, pickupLat: $pickupLat, pickupLng: $pickupLng, destLat: $destLat, destLng: $destLng, date: $date, recordedAt: $recordedAt, price: $price, status: $status, driverId: $driverId, driverName: $driverName, vehiclePlate: $vehiclePlate, vehicleType: $vehicleType, driverRating: $driverRating)';
  }
}

/// @nodoc
abstract mixin class _$RideHistoryCopyWith<$Res>
    implements $RideHistoryCopyWith<$Res> {
  factory _$RideHistoryCopyWith(
    _RideHistory value,
    $Res Function(_RideHistory) _then,
  ) = __$RideHistoryCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(fromJson: _text) String id,
    @JsonKey(
      name: 'booking_reference',
      readValue: _readBookingReference,
      fromJson: _trimmedText,
    )
    String bookingReference,
    @JsonKey(readValue: _readPickup, fromJson: _text) String pickup,
    @JsonKey(readValue: _readDestination, fromJson: _text) String destination,
    @JsonKey(readValue: _readPickupLat, fromJson: SafeParse.toDouble)
    double pickupLat,
    @JsonKey(readValue: _readPickupLng, fromJson: SafeParse.toDouble)
    double pickupLng,
    @JsonKey(readValue: _readDestLat, fromJson: SafeParse.toDouble)
    double destLat,
    @JsonKey(readValue: _readDestLng, fromJson: SafeParse.toDouble)
    double destLng,
    @JsonKey(readValue: _readDate, fromJson: _text) String date,
    @JsonKey(readValue: _readRecordedAt, fromJson: _localTime)
    DateTime? recordedAt,
    @JsonKey(readValue: _readPrice, fromJson: _text) String price,
    @JsonKey(fromJson: _text) String status,
    @JsonKey(readValue: _readDriverId, fromJson: _text) String driverId,
    @JsonKey(readValue: _readDriverName, fromJson: _text) String driverName,
    @JsonKey(readValue: _readVehiclePlate, fromJson: _text) String vehiclePlate,
    @JsonKey(readValue: _readVehicleType, fromJson: _text) String vehicleType,
    @JsonKey(readValue: _readDriverRating, fromJson: SafeParse.toNullableDouble)
    double? driverRating,
  });
}

/// @nodoc
class __$RideHistoryCopyWithImpl<$Res> implements _$RideHistoryCopyWith<$Res> {
  __$RideHistoryCopyWithImpl(this._self, this._then);

  final _RideHistory _self;
  final $Res Function(_RideHistory) _then;

  /// Create a copy of RideHistory
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? bookingReference = null,
    Object? pickup = null,
    Object? destination = null,
    Object? pickupLat = null,
    Object? pickupLng = null,
    Object? destLat = null,
    Object? destLng = null,
    Object? date = null,
    Object? recordedAt = freezed,
    Object? price = null,
    Object? status = null,
    Object? driverId = null,
    Object? driverName = null,
    Object? vehiclePlate = null,
    Object? vehicleType = null,
    Object? driverRating = freezed,
  }) {
    return _then(
      _RideHistory(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        bookingReference: null == bookingReference
            ? _self.bookingReference
            : bookingReference // ignore: cast_nullable_to_non_nullable
                  as String,
        pickup: null == pickup
            ? _self.pickup
            : pickup // ignore: cast_nullable_to_non_nullable
                  as String,
        destination: null == destination
            ? _self.destination
            : destination // ignore: cast_nullable_to_non_nullable
                  as String,
        pickupLat: null == pickupLat
            ? _self.pickupLat
            : pickupLat // ignore: cast_nullable_to_non_nullable
                  as double,
        pickupLng: null == pickupLng
            ? _self.pickupLng
            : pickupLng // ignore: cast_nullable_to_non_nullable
                  as double,
        destLat: null == destLat
            ? _self.destLat
            : destLat // ignore: cast_nullable_to_non_nullable
                  as double,
        destLng: null == destLng
            ? _self.destLng
            : destLng // ignore: cast_nullable_to_non_nullable
                  as double,
        date: null == date
            ? _self.date
            : date // ignore: cast_nullable_to_non_nullable
                  as String,
        recordedAt: freezed == recordedAt
            ? _self.recordedAt
            : recordedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        price: null == price
            ? _self.price
            : price // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        driverId: null == driverId
            ? _self.driverId
            : driverId // ignore: cast_nullable_to_non_nullable
                  as String,
        driverName: null == driverName
            ? _self.driverName
            : driverName // ignore: cast_nullable_to_non_nullable
                  as String,
        vehiclePlate: null == vehiclePlate
            ? _self.vehiclePlate
            : vehiclePlate // ignore: cast_nullable_to_non_nullable
                  as String,
        vehicleType: null == vehicleType
            ? _self.vehicleType
            : vehicleType // ignore: cast_nullable_to_non_nullable
                  as String,
        driverRating: freezed == driverRating
            ? _self.driverRating
            : driverRating // ignore: cast_nullable_to_non_nullable
                  as double?,
      ),
    );
  }
}
