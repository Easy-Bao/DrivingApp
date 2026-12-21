// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ride_update.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RideUpdate {
  @JsonKey(fromJson: _status)
  RideStatus get status;
  @JsonKey(readValue: _readDriverId, fromJson: _nullableString)
  String? get driverId;
  @JsonKey(readValue: _readDriverName, fromJson: _driverName)
  String get driverName;
  @JsonKey(readValue: _readVehiclePlate, fromJson: _vehiclePlate)
  String get vehiclePlate;
  @JsonKey(readValue: _readVehicleType, fromJson: _vehicleType)
  String get vehicleType;
  @JsonKey(name: 'pickup_latitude', fromJson: SafeParse.toNullableDouble)
  double? get pickupLat;
  @JsonKey(name: 'pickup_longitude', fromJson: SafeParse.toNullableDouble)
  double? get pickupLng;
  @JsonKey(name: 'dropoff_latitude', fromJson: SafeParse.toNullableDouble)
  double? get destinationLat;
  @JsonKey(name: 'dropoff_longitude', fromJson: SafeParse.toNullableDouble)
  double? get destinationLng;

  /// Create a copy of RideUpdate
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideUpdateCopyWith<RideUpdate> get copyWith =>
      _$RideUpdateCopyWithImpl<RideUpdate>(this as RideUpdate, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as RideUpdate;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideUpdate &&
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
            (identical(other.pickupLat, _this.pickupLat) ||
                other.pickupLat == _this.pickupLat) &&
            (identical(other.pickupLng, _this.pickupLng) ||
                other.pickupLng == _this.pickupLng) &&
            (identical(other.destinationLat, _this.destinationLat) ||
                other.destinationLat == _this.destinationLat) &&
            (identical(other.destinationLng, _this.destinationLng) ||
                other.destinationLng == _this.destinationLng));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as RideUpdate;
    return Object.hash(
      runtimeType,
      _this.status,
      _this.driverId,
      _this.driverName,
      _this.vehiclePlate,
      _this.vehicleType,
      _this.pickupLat,
      _this.pickupLng,
      _this.destinationLat,
      _this.destinationLng,
    );
  }

  @override
  String toString() {
    final _this = this as RideUpdate;
    return 'RideUpdate(status: ${_this.status}, driverId: ${_this.driverId}, driverName: ${_this.driverName}, vehiclePlate: ${_this.vehiclePlate}, vehicleType: ${_this.vehicleType}, pickupLat: ${_this.pickupLat}, pickupLng: ${_this.pickupLng}, destinationLat: ${_this.destinationLat}, destinationLng: ${_this.destinationLng})';
  }
}

/// @nodoc
abstract mixin class $RideUpdateCopyWith<$Res> {
  factory $RideUpdateCopyWith(
    RideUpdate value,
    $Res Function(RideUpdate) _then,
  ) = _$RideUpdateCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(fromJson: _status) RideStatus status,
    @JsonKey(readValue: _readDriverId, fromJson: _nullableString)
    String? driverId,
    @JsonKey(readValue: _readDriverName, fromJson: _driverName)
    String driverName,
    @JsonKey(readValue: _readVehiclePlate, fromJson: _vehiclePlate)
    String vehiclePlate,
    @JsonKey(readValue: _readVehicleType, fromJson: _vehicleType)
    String vehicleType,
    @JsonKey(name: 'pickup_latitude', fromJson: SafeParse.toNullableDouble)
    double? pickupLat,
    @JsonKey(name: 'pickup_longitude', fromJson: SafeParse.toNullableDouble)
    double? pickupLng,
    @JsonKey(name: 'dropoff_latitude', fromJson: SafeParse.toNullableDouble)
    double? destinationLat,
    @JsonKey(name: 'dropoff_longitude', fromJson: SafeParse.toNullableDouble)
    double? destinationLng,
  });
}

/// @nodoc
class _$RideUpdateCopyWithImpl<$Res> implements $RideUpdateCopyWith<$Res> {
  _$RideUpdateCopyWithImpl(this._self, this._then);

  final RideUpdate _self;
  final $Res Function(RideUpdate) _then;

  /// Create a copy of RideUpdate
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? status = null,
    Object? driverId = freezed,
    Object? driverName = null,
    Object? vehiclePlate = null,
    Object? vehicleType = null,
    Object? pickupLat = freezed,
    Object? pickupLng = freezed,
    Object? destinationLat = freezed,
    Object? destinationLng = freezed,
  }) {
    return _then(
      RideUpdate(
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as RideStatus,
        driverId: freezed == driverId
            ? _self.driverId
            : driverId // ignore: cast_nullable_to_non_nullable
                  as String?,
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
        pickupLat: freezed == pickupLat
            ? _self.pickupLat
            : pickupLat // ignore: cast_nullable_to_non_nullable
                  as double?,
        pickupLng: freezed == pickupLng
            ? _self.pickupLng
            : pickupLng // ignore: cast_nullable_to_non_nullable
                  as double?,
        destinationLat: freezed == destinationLat
            ? _self.destinationLat
            : destinationLat // ignore: cast_nullable_to_non_nullable
                  as double?,
        destinationLng: freezed == destinationLng
            ? _self.destinationLng
            : destinationLng // ignore: cast_nullable_to_non_nullable
                  as double?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable(createToJson: false)
class _RideUpdate implements RideUpdate {
  const _RideUpdate({
    @JsonKey(fromJson: _status) required this.status,
    @JsonKey(readValue: _readDriverId, fromJson: _nullableString) this.driverId,
    @JsonKey(readValue: _readDriverName, fromJson: _driverName)
    this.driverName = 'Driver',
    @JsonKey(readValue: _readVehiclePlate, fromJson: _vehiclePlate)
    this.vehiclePlate = '—',
    @JsonKey(readValue: _readVehicleType, fromJson: _vehicleType)
    this.vehicleType = 'Bao Bao',
    @JsonKey(name: 'pickup_latitude', fromJson: SafeParse.toNullableDouble)
    this.pickupLat,
    @JsonKey(name: 'pickup_longitude', fromJson: SafeParse.toNullableDouble)
    this.pickupLng,
    @JsonKey(name: 'dropoff_latitude', fromJson: SafeParse.toNullableDouble)
    this.destinationLat,
    @JsonKey(name: 'dropoff_longitude', fromJson: SafeParse.toNullableDouble)
    this.destinationLng,
  });
  factory _RideUpdate.fromJson(Map<String, dynamic> json) =>
      _$RideUpdateFromJson(json);

  @override
  @JsonKey(fromJson: _status)
  final RideStatus status;
  @override
  @JsonKey(readValue: _readDriverId, fromJson: _nullableString)
  final String? driverId;
  @override
  @JsonKey(readValue: _readDriverName, fromJson: _driverName)
  final String driverName;
  @override
  @JsonKey(readValue: _readVehiclePlate, fromJson: _vehiclePlate)
  final String vehiclePlate;
  @override
  @JsonKey(readValue: _readVehicleType, fromJson: _vehicleType)
  final String vehicleType;
  @override
  @JsonKey(name: 'pickup_latitude', fromJson: SafeParse.toNullableDouble)
  final double? pickupLat;
  @override
  @JsonKey(name: 'pickup_longitude', fromJson: SafeParse.toNullableDouble)
  final double? pickupLng;
  @override
  @JsonKey(name: 'dropoff_latitude', fromJson: SafeParse.toNullableDouble)
  final double? destinationLat;
  @override
  @JsonKey(name: 'dropoff_longitude', fromJson: SafeParse.toNullableDouble)
  final double? destinationLng;

  /// Create a copy of RideUpdate
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RideUpdateCopyWith<_RideUpdate> get copyWith =>
      __$RideUpdateCopyWithImpl<_RideUpdate>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RideUpdate &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.driverId, driverId) ||
                other.driverId == driverId) &&
            (identical(other.driverName, driverName) ||
                other.driverName == driverName) &&
            (identical(other.vehiclePlate, vehiclePlate) ||
                other.vehiclePlate == vehiclePlate) &&
            (identical(other.vehicleType, vehicleType) ||
                other.vehicleType == vehicleType) &&
            (identical(other.pickupLat, pickupLat) ||
                other.pickupLat == pickupLat) &&
            (identical(other.pickupLng, pickupLng) ||
                other.pickupLng == pickupLng) &&
            (identical(other.destinationLat, destinationLat) ||
                other.destinationLat == destinationLat) &&
            (identical(other.destinationLng, destinationLng) ||
                other.destinationLng == destinationLng));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      status,
      driverId,
      driverName,
      vehiclePlate,
      vehicleType,
      pickupLat,
      pickupLng,
      destinationLat,
      destinationLng,
    );
  }

  @override
  String toString() {
    return 'RideUpdate(status: $status, driverId: $driverId, driverName: $driverName, vehiclePlate: $vehiclePlate, vehicleType: $vehicleType, pickupLat: $pickupLat, pickupLng: $pickupLng, destinationLat: $destinationLat, destinationLng: $destinationLng)';
  }
}

/// @nodoc
abstract mixin class _$RideUpdateCopyWith<$Res>
    implements $RideUpdateCopyWith<$Res> {
  factory _$RideUpdateCopyWith(
    _RideUpdate value,
    $Res Function(_RideUpdate) _then,
  ) = __$RideUpdateCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(fromJson: _status) RideStatus status,
    @JsonKey(readValue: _readDriverId, fromJson: _nullableString)
    String? driverId,
    @JsonKey(readValue: _readDriverName, fromJson: _driverName)
    String driverName,
    @JsonKey(readValue: _readVehiclePlate, fromJson: _vehiclePlate)
    String vehiclePlate,
    @JsonKey(readValue: _readVehicleType, fromJson: _vehicleType)
    String vehicleType,
    @JsonKey(name: 'pickup_latitude', fromJson: SafeParse.toNullableDouble)
    double? pickupLat,
    @JsonKey(name: 'pickup_longitude', fromJson: SafeParse.toNullableDouble)
    double? pickupLng,
    @JsonKey(name: 'dropoff_latitude', fromJson: SafeParse.toNullableDouble)
    double? destinationLat,
    @JsonKey(name: 'dropoff_longitude', fromJson: SafeParse.toNullableDouble)
    double? destinationLng,
  });
}

/// @nodoc
class __$RideUpdateCopyWithImpl<$Res> implements _$RideUpdateCopyWith<$Res> {
  __$RideUpdateCopyWithImpl(this._self, this._then);

  final _RideUpdate _self;
  final $Res Function(_RideUpdate) _then;

  /// Create a copy of RideUpdate
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? status = null,
    Object? driverId = freezed,
    Object? driverName = null,
    Object? vehiclePlate = null,
    Object? vehicleType = null,
    Object? pickupLat = freezed,
    Object? pickupLng = freezed,
    Object? destinationLat = freezed,
    Object? destinationLng = freezed,
  }) {
    return _then(
      _RideUpdate(
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as RideStatus,
        driverId: freezed == driverId
            ? _self.driverId
            : driverId // ignore: cast_nullable_to_non_nullable
                  as String?,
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
        pickupLat: freezed == pickupLat
            ? _self.pickupLat
            : pickupLat // ignore: cast_nullable_to_non_nullable
                  as double?,
        pickupLng: freezed == pickupLng
            ? _self.pickupLng
            : pickupLng // ignore: cast_nullable_to_non_nullable
                  as double?,
        destinationLat: freezed == destinationLat
            ? _self.destinationLat
            : destinationLat // ignore: cast_nullable_to_non_nullable
                  as double?,
        destinationLng: freezed == destinationLng
            ? _self.destinationLng
            : destinationLng // ignore: cast_nullable_to_non_nullable
                  as double?,
      ),
    );
  }
}
