// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ride_snapshot.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RideSnapshot {
  @JsonKey(fromJson: readTrimmedString)
  String get id;
  @JsonKey(readValue: _readBookingReference, fromJson: readTrimmedString)
  String get bookingReference;
  @JsonKey(fromJson: _readStatus)
  String get status;
  @JsonKey(readValue: _readPickupName, fromJson: _readPickupLabel)
  String get pickupName;
  @JsonKey(readValue: _readDropoffName, fromJson: _readDropoffLabel)
  String get dropoffName;
  @JsonKey(readValue: _readPassengerId, fromJson: readTrimmedNonEmpty)
  String? get passengerId;
  @JsonKey(readValue: _readPassengerName, fromJson: readTrimmedNonEmpty)
  String? get passengerName;
  @JsonKey(readValue: _readPassengerCount, fromJson: passengerCountOrOne)
  int get passengerCount;
  @JsonKey(readValue: _readDriverId, fromJson: readTrimmedNonEmpty)
  String? get driverId;
  @JsonKey(readValue: _readDriverName, fromJson: readTrimmedNonEmpty)
  String? get driverName;
  @JsonKey(readValue: _readVehicleType, fromJson: readTrimmedNonEmpty)
  String? get vehicleType;
  @JsonKey(readValue: _readPlateNumber, fromJson: readTrimmedNonEmpty)
  String? get plateNumber;
  @JsonKey(readValue: _readPickupLatitude, fromJson: readNullableDouble)
  double? get pickupLatitude;
  @JsonKey(readValue: _readPickupLongitude, fromJson: readNullableDouble)
  double? get pickupLongitude;
  @JsonKey(readValue: _readDropoffLatitude, fromJson: readNullableDouble)
  double? get dropoffLatitude;
  @JsonKey(readValue: _readDropoffLongitude, fromJson: readNullableDouble)
  double? get dropoffLongitude;
  @JsonKey(readValue: _readDistanceKm, fromJson: readNullableDouble)
  double? get distanceKm;
  @JsonKey(readValue: _readDurationMinutes, fromJson: readNullableDouble)
  double? get durationMinutes;
  @JsonKey(readValue: _readFareAmount)
  int? get fareAmount;
  @JsonKey(readValue: _readDriverRating, fromJson: readNullableDouble)
  double? get driverRating;
  @JsonKey(readValue: _readCreatedAt, fromJson: readNullableUtcDateTime)
  DateTime? get createdAt;
  @JsonKey(readValue: _readArrivedAt, fromJson: readNullableUtcDateTime)
  DateTime? get arrivedAt;
  @JsonKey(readValue: _readWaitingUntil, fromJson: readNullableUtcDateTime)
  DateTime? get waitingUntil;
  @JsonKey(readValue: _readPaymentStatus, fromJson: readLowerTrimmedNonEmpty)
  String? get paymentStatus;
  @JsonKey(readValue: _readCashReceivedAt, fromJson: readNullableUtcDateTime)
  DateTime? get cashReceivedAt;
  @JsonKey(readValue: _readCashOutcome, fromJson: readLowerTrimmedNonEmpty)
  String? get cashOutcome;
  @JsonKey(readValue: _readCashReceivedAmount, fromJson: readRoundedInt)
  int? get cashReceivedAmount;
  @JsonKey(readValue: _readCashChangeAmount, fromJson: readRoundedInt)
  int? get cashChangeAmount;
  @JsonKey(readValue: _readCompletedAt, fromJson: readNullableUtcDateTime)
  DateTime? get completedAt;
  @JsonKey(readValue: _readCashSettled)
  bool get cashSettled;

  /// Create a copy of RideSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideSnapshotCopyWith<RideSnapshot> get copyWith =>
      _$RideSnapshotCopyWithImpl<RideSnapshot>(
        this as RideSnapshot,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as RideSnapshot;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideSnapshot &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.bookingReference, _this.bookingReference) ||
                other.bookingReference == _this.bookingReference) &&
            (identical(other.status, _this.status) ||
                other.status == _this.status) &&
            (identical(other.pickupName, _this.pickupName) ||
                other.pickupName == _this.pickupName) &&
            (identical(other.dropoffName, _this.dropoffName) ||
                other.dropoffName == _this.dropoffName) &&
            (identical(other.passengerId, _this.passengerId) ||
                other.passengerId == _this.passengerId) &&
            (identical(other.passengerName, _this.passengerName) ||
                other.passengerName == _this.passengerName) &&
            (identical(other.passengerCount, _this.passengerCount) ||
                other.passengerCount == _this.passengerCount) &&
            (identical(other.driverId, _this.driverId) ||
                other.driverId == _this.driverId) &&
            (identical(other.driverName, _this.driverName) ||
                other.driverName == _this.driverName) &&
            (identical(other.vehicleType, _this.vehicleType) ||
                other.vehicleType == _this.vehicleType) &&
            (identical(other.plateNumber, _this.plateNumber) ||
                other.plateNumber == _this.plateNumber) &&
            (identical(other.pickupLatitude, _this.pickupLatitude) ||
                other.pickupLatitude == _this.pickupLatitude) &&
            (identical(other.pickupLongitude, _this.pickupLongitude) ||
                other.pickupLongitude == _this.pickupLongitude) &&
            (identical(other.dropoffLatitude, _this.dropoffLatitude) ||
                other.dropoffLatitude == _this.dropoffLatitude) &&
            (identical(other.dropoffLongitude, _this.dropoffLongitude) ||
                other.dropoffLongitude == _this.dropoffLongitude) &&
            (identical(other.distanceKm, _this.distanceKm) ||
                other.distanceKm == _this.distanceKm) &&
            (identical(other.durationMinutes, _this.durationMinutes) ||
                other.durationMinutes == _this.durationMinutes) &&
            (identical(other.fareAmount, _this.fareAmount) ||
                other.fareAmount == _this.fareAmount) &&
            (identical(other.driverRating, _this.driverRating) ||
                other.driverRating == _this.driverRating) &&
            (identical(other.createdAt, _this.createdAt) ||
                other.createdAt == _this.createdAt) &&
            (identical(other.arrivedAt, _this.arrivedAt) ||
                other.arrivedAt == _this.arrivedAt) &&
            (identical(other.waitingUntil, _this.waitingUntil) ||
                other.waitingUntil == _this.waitingUntil) &&
            (identical(other.paymentStatus, _this.paymentStatus) ||
                other.paymentStatus == _this.paymentStatus) &&
            (identical(other.cashReceivedAt, _this.cashReceivedAt) ||
                other.cashReceivedAt == _this.cashReceivedAt) &&
            (identical(other.cashOutcome, _this.cashOutcome) ||
                other.cashOutcome == _this.cashOutcome) &&
            (identical(other.cashReceivedAmount, _this.cashReceivedAmount) ||
                other.cashReceivedAmount == _this.cashReceivedAmount) &&
            (identical(other.cashChangeAmount, _this.cashChangeAmount) ||
                other.cashChangeAmount == _this.cashChangeAmount) &&
            (identical(other.completedAt, _this.completedAt) ||
                other.completedAt == _this.completedAt) &&
            (identical(other.cashSettled, _this.cashSettled) ||
                other.cashSettled == _this.cashSettled));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as RideSnapshot;
    return Object.hashAll([
      runtimeType,
      _this.id,
      _this.bookingReference,
      _this.status,
      _this.pickupName,
      _this.dropoffName,
      _this.passengerId,
      _this.passengerName,
      _this.passengerCount,
      _this.driverId,
      _this.driverName,
      _this.vehicleType,
      _this.plateNumber,
      _this.pickupLatitude,
      _this.pickupLongitude,
      _this.dropoffLatitude,
      _this.dropoffLongitude,
      _this.distanceKm,
      _this.durationMinutes,
      _this.fareAmount,
      _this.driverRating,
      _this.createdAt,
      _this.arrivedAt,
      _this.waitingUntil,
      _this.paymentStatus,
      _this.cashReceivedAt,
      _this.cashOutcome,
      _this.cashReceivedAmount,
      _this.cashChangeAmount,
      _this.completedAt,
      _this.cashSettled,
    ]);
  }

  @override
  String toString() {
    final _this = this as RideSnapshot;
    return 'RideSnapshot(id: ${_this.id}, bookingReference: ${_this.bookingReference}, status: ${_this.status}, pickupName: ${_this.pickupName}, dropoffName: ${_this.dropoffName}, passengerId: ${_this.passengerId}, passengerName: ${_this.passengerName}, passengerCount: ${_this.passengerCount}, driverId: ${_this.driverId}, driverName: ${_this.driverName}, vehicleType: ${_this.vehicleType}, plateNumber: ${_this.plateNumber}, pickupLatitude: ${_this.pickupLatitude}, pickupLongitude: ${_this.pickupLongitude}, dropoffLatitude: ${_this.dropoffLatitude}, dropoffLongitude: ${_this.dropoffLongitude}, distanceKm: ${_this.distanceKm}, durationMinutes: ${_this.durationMinutes}, fareAmount: ${_this.fareAmount}, driverRating: ${_this.driverRating}, createdAt: ${_this.createdAt}, arrivedAt: ${_this.arrivedAt}, waitingUntil: ${_this.waitingUntil}, paymentStatus: ${_this.paymentStatus}, cashReceivedAt: ${_this.cashReceivedAt}, cashOutcome: ${_this.cashOutcome}, cashReceivedAmount: ${_this.cashReceivedAmount}, cashChangeAmount: ${_this.cashChangeAmount}, completedAt: ${_this.completedAt}, cashSettled: ${_this.cashSettled})';
  }
}

/// @nodoc
abstract mixin class $RideSnapshotCopyWith<$Res> {
  factory $RideSnapshotCopyWith(
    RideSnapshot value,
    $Res Function(RideSnapshot) _then,
  ) = _$RideSnapshotCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(fromJson: readTrimmedString) String id,
    @JsonKey(readValue: _readBookingReference, fromJson: readTrimmedString)
    String bookingReference,
    @JsonKey(fromJson: _readStatus) String status,
    @JsonKey(readValue: _readPickupName, fromJson: _readPickupLabel)
    String pickupName,
    @JsonKey(readValue: _readDropoffName, fromJson: _readDropoffLabel)
    String dropoffName,
    @JsonKey(readValue: _readPassengerId, fromJson: readTrimmedNonEmpty)
    String? passengerId,
    @JsonKey(readValue: _readPassengerName, fromJson: readTrimmedNonEmpty)
    String? passengerName,
    @JsonKey(readValue: _readPassengerCount, fromJson: passengerCountOrOne)
    int passengerCount,
    @JsonKey(readValue: _readDriverId, fromJson: readTrimmedNonEmpty)
    String? driverId,
    @JsonKey(readValue: _readDriverName, fromJson: readTrimmedNonEmpty)
    String? driverName,
    @JsonKey(readValue: _readVehicleType, fromJson: readTrimmedNonEmpty)
    String? vehicleType,
    @JsonKey(readValue: _readPlateNumber, fromJson: readTrimmedNonEmpty)
    String? plateNumber,
    @JsonKey(readValue: _readPickupLatitude, fromJson: readNullableDouble)
    double? pickupLatitude,
    @JsonKey(readValue: _readPickupLongitude, fromJson: readNullableDouble)
    double? pickupLongitude,
    @JsonKey(readValue: _readDropoffLatitude, fromJson: readNullableDouble)
    double? dropoffLatitude,
    @JsonKey(readValue: _readDropoffLongitude, fromJson: readNullableDouble)
    double? dropoffLongitude,
    @JsonKey(readValue: _readDistanceKm, fromJson: readNullableDouble)
    double? distanceKm,
    @JsonKey(readValue: _readDurationMinutes, fromJson: readNullableDouble)
    double? durationMinutes,
    @JsonKey(readValue: _readFareAmount) int? fareAmount,
    @JsonKey(readValue: _readDriverRating, fromJson: readNullableDouble)
    double? driverRating,
    @JsonKey(readValue: _readCreatedAt, fromJson: readNullableUtcDateTime)
    DateTime? createdAt,
    @JsonKey(readValue: _readArrivedAt, fromJson: readNullableUtcDateTime)
    DateTime? arrivedAt,
    @JsonKey(readValue: _readWaitingUntil, fromJson: readNullableUtcDateTime)
    DateTime? waitingUntil,
    @JsonKey(readValue: _readPaymentStatus, fromJson: readLowerTrimmedNonEmpty)
    String? paymentStatus,
    @JsonKey(readValue: _readCashReceivedAt, fromJson: readNullableUtcDateTime)
    DateTime? cashReceivedAt,
    @JsonKey(readValue: _readCashOutcome, fromJson: readLowerTrimmedNonEmpty)
    String? cashOutcome,
    @JsonKey(readValue: _readCashReceivedAmount, fromJson: readRoundedInt)
    int? cashReceivedAmount,
    @JsonKey(readValue: _readCashChangeAmount, fromJson: readRoundedInt)
    int? cashChangeAmount,
    @JsonKey(readValue: _readCompletedAt, fromJson: readNullableUtcDateTime)
    DateTime? completedAt,
    @JsonKey(readValue: _readCashSettled) bool cashSettled,
  });
}

/// @nodoc
class _$RideSnapshotCopyWithImpl<$Res> implements $RideSnapshotCopyWith<$Res> {
  _$RideSnapshotCopyWithImpl(this._self, this._then);

  final RideSnapshot _self;
  final $Res Function(RideSnapshot) _then;

  /// Create a copy of RideSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? bookingReference = null,
    Object? status = null,
    Object? pickupName = null,
    Object? dropoffName = null,
    Object? passengerId = freezed,
    Object? passengerName = freezed,
    Object? passengerCount = null,
    Object? driverId = freezed,
    Object? driverName = freezed,
    Object? vehicleType = freezed,
    Object? plateNumber = freezed,
    Object? pickupLatitude = freezed,
    Object? pickupLongitude = freezed,
    Object? dropoffLatitude = freezed,
    Object? dropoffLongitude = freezed,
    Object? distanceKm = freezed,
    Object? durationMinutes = freezed,
    Object? fareAmount = freezed,
    Object? driverRating = freezed,
    Object? createdAt = freezed,
    Object? arrivedAt = freezed,
    Object? waitingUntil = freezed,
    Object? paymentStatus = freezed,
    Object? cashReceivedAt = freezed,
    Object? cashOutcome = freezed,
    Object? cashReceivedAmount = freezed,
    Object? cashChangeAmount = freezed,
    Object? completedAt = freezed,
    Object? cashSettled = null,
  }) {
    return _then(
      RideSnapshot(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        bookingReference: null == bookingReference
            ? _self.bookingReference
            : bookingReference // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        pickupName: null == pickupName
            ? _self.pickupName
            : pickupName // ignore: cast_nullable_to_non_nullable
                  as String,
        dropoffName: null == dropoffName
            ? _self.dropoffName
            : dropoffName // ignore: cast_nullable_to_non_nullable
                  as String,
        passengerId: freezed == passengerId
            ? _self.passengerId
            : passengerId // ignore: cast_nullable_to_non_nullable
                  as String?,
        passengerName: freezed == passengerName
            ? _self.passengerName
            : passengerName // ignore: cast_nullable_to_non_nullable
                  as String?,
        passengerCount: null == passengerCount
            ? _self.passengerCount
            : passengerCount // ignore: cast_nullable_to_non_nullable
                  as int,
        driverId: freezed == driverId
            ? _self.driverId
            : driverId // ignore: cast_nullable_to_non_nullable
                  as String?,
        driverName: freezed == driverName
            ? _self.driverName
            : driverName // ignore: cast_nullable_to_non_nullable
                  as String?,
        vehicleType: freezed == vehicleType
            ? _self.vehicleType
            : vehicleType // ignore: cast_nullable_to_non_nullable
                  as String?,
        plateNumber: freezed == plateNumber
            ? _self.plateNumber
            : plateNumber // ignore: cast_nullable_to_non_nullable
                  as String?,
        pickupLatitude: freezed == pickupLatitude
            ? _self.pickupLatitude
            : pickupLatitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        pickupLongitude: freezed == pickupLongitude
            ? _self.pickupLongitude
            : pickupLongitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        dropoffLatitude: freezed == dropoffLatitude
            ? _self.dropoffLatitude
            : dropoffLatitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        dropoffLongitude: freezed == dropoffLongitude
            ? _self.dropoffLongitude
            : dropoffLongitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        distanceKm: freezed == distanceKm
            ? _self.distanceKm
            : distanceKm // ignore: cast_nullable_to_non_nullable
                  as double?,
        durationMinutes: freezed == durationMinutes
            ? _self.durationMinutes
            : durationMinutes // ignore: cast_nullable_to_non_nullable
                  as double?,
        fareAmount: freezed == fareAmount
            ? _self.fareAmount
            : fareAmount // ignore: cast_nullable_to_non_nullable
                  as int?,
        driverRating: freezed == driverRating
            ? _self.driverRating
            : driverRating // ignore: cast_nullable_to_non_nullable
                  as double?,
        createdAt: freezed == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        arrivedAt: freezed == arrivedAt
            ? _self.arrivedAt
            : arrivedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        waitingUntil: freezed == waitingUntil
            ? _self.waitingUntil
            : waitingUntil // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        paymentStatus: freezed == paymentStatus
            ? _self.paymentStatus
            : paymentStatus // ignore: cast_nullable_to_non_nullable
                  as String?,
        cashReceivedAt: freezed == cashReceivedAt
            ? _self.cashReceivedAt
            : cashReceivedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        cashOutcome: freezed == cashOutcome
            ? _self.cashOutcome
            : cashOutcome // ignore: cast_nullable_to_non_nullable
                  as String?,
        cashReceivedAmount: freezed == cashReceivedAmount
            ? _self.cashReceivedAmount
            : cashReceivedAmount // ignore: cast_nullable_to_non_nullable
                  as int?,
        cashChangeAmount: freezed == cashChangeAmount
            ? _self.cashChangeAmount
            : cashChangeAmount // ignore: cast_nullable_to_non_nullable
                  as int?,
        completedAt: freezed == completedAt
            ? _self.completedAt
            : completedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        cashSettled: null == cashSettled
            ? _self.cashSettled
            : cashSettled // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable(createToJson: false)
class _RideSnapshot extends RideSnapshot {
  const _RideSnapshot({
    @JsonKey(fromJson: readTrimmedString) required this.id,
    @JsonKey(readValue: _readBookingReference, fromJson: readTrimmedString)
    this.bookingReference = '',
    @JsonKey(fromJson: _readStatus) required this.status,
    @JsonKey(readValue: _readPickupName, fromJson: _readPickupLabel)
    required this.pickupName,
    @JsonKey(readValue: _readDropoffName, fromJson: _readDropoffLabel)
    required this.dropoffName,
    @JsonKey(readValue: _readPassengerId, fromJson: readTrimmedNonEmpty)
    this.passengerId,
    @JsonKey(readValue: _readPassengerName, fromJson: readTrimmedNonEmpty)
    this.passengerName,
    @JsonKey(readValue: _readPassengerCount, fromJson: passengerCountOrOne)
    this.passengerCount = 1,
    @JsonKey(readValue: _readDriverId, fromJson: readTrimmedNonEmpty)
    this.driverId,
    @JsonKey(readValue: _readDriverName, fromJson: readTrimmedNonEmpty)
    this.driverName,
    @JsonKey(readValue: _readVehicleType, fromJson: readTrimmedNonEmpty)
    this.vehicleType,
    @JsonKey(readValue: _readPlateNumber, fromJson: readTrimmedNonEmpty)
    this.plateNumber,
    @JsonKey(readValue: _readPickupLatitude, fromJson: readNullableDouble)
    this.pickupLatitude,
    @JsonKey(readValue: _readPickupLongitude, fromJson: readNullableDouble)
    this.pickupLongitude,
    @JsonKey(readValue: _readDropoffLatitude, fromJson: readNullableDouble)
    this.dropoffLatitude,
    @JsonKey(readValue: _readDropoffLongitude, fromJson: readNullableDouble)
    this.dropoffLongitude,
    @JsonKey(readValue: _readDistanceKm, fromJson: readNullableDouble)
    this.distanceKm,
    @JsonKey(readValue: _readDurationMinutes, fromJson: readNullableDouble)
    this.durationMinutes,
    @JsonKey(readValue: _readFareAmount) this.fareAmount,
    @JsonKey(readValue: _readDriverRating, fromJson: readNullableDouble)
    this.driverRating,
    @JsonKey(readValue: _readCreatedAt, fromJson: readNullableUtcDateTime)
    this.createdAt,
    @JsonKey(readValue: _readArrivedAt, fromJson: readNullableUtcDateTime)
    this.arrivedAt,
    @JsonKey(readValue: _readWaitingUntil, fromJson: readNullableUtcDateTime)
    this.waitingUntil,
    @JsonKey(readValue: _readPaymentStatus, fromJson: readLowerTrimmedNonEmpty)
    this.paymentStatus,
    @JsonKey(readValue: _readCashReceivedAt, fromJson: readNullableUtcDateTime)
    this.cashReceivedAt,
    @JsonKey(readValue: _readCashOutcome, fromJson: readLowerTrimmedNonEmpty)
    this.cashOutcome,
    @JsonKey(readValue: _readCashReceivedAmount, fromJson: readRoundedInt)
    this.cashReceivedAmount,
    @JsonKey(readValue: _readCashChangeAmount, fromJson: readRoundedInt)
    this.cashChangeAmount,
    @JsonKey(readValue: _readCompletedAt, fromJson: readNullableUtcDateTime)
    this.completedAt,
    @JsonKey(readValue: _readCashSettled) this.cashSettled = false,
  }) : super._();
  factory _RideSnapshot.fromJson(Map<String, dynamic> json) =>
      _$RideSnapshotFromJson(json);

  @override
  @JsonKey(fromJson: readTrimmedString)
  final String id;
  @override
  @JsonKey(readValue: _readBookingReference, fromJson: readTrimmedString)
  final String bookingReference;
  @override
  @JsonKey(fromJson: _readStatus)
  final String status;
  @override
  @JsonKey(readValue: _readPickupName, fromJson: _readPickupLabel)
  final String pickupName;
  @override
  @JsonKey(readValue: _readDropoffName, fromJson: _readDropoffLabel)
  final String dropoffName;
  @override
  @JsonKey(readValue: _readPassengerId, fromJson: readTrimmedNonEmpty)
  final String? passengerId;
  @override
  @JsonKey(readValue: _readPassengerName, fromJson: readTrimmedNonEmpty)
  final String? passengerName;
  @override
  @JsonKey(readValue: _readPassengerCount, fromJson: passengerCountOrOne)
  final int passengerCount;
  @override
  @JsonKey(readValue: _readDriverId, fromJson: readTrimmedNonEmpty)
  final String? driverId;
  @override
  @JsonKey(readValue: _readDriverName, fromJson: readTrimmedNonEmpty)
  final String? driverName;
  @override
  @JsonKey(readValue: _readVehicleType, fromJson: readTrimmedNonEmpty)
  final String? vehicleType;
  @override
  @JsonKey(readValue: _readPlateNumber, fromJson: readTrimmedNonEmpty)
  final String? plateNumber;
  @override
  @JsonKey(readValue: _readPickupLatitude, fromJson: readNullableDouble)
  final double? pickupLatitude;
  @override
  @JsonKey(readValue: _readPickupLongitude, fromJson: readNullableDouble)
  final double? pickupLongitude;
  @override
  @JsonKey(readValue: _readDropoffLatitude, fromJson: readNullableDouble)
  final double? dropoffLatitude;
  @override
  @JsonKey(readValue: _readDropoffLongitude, fromJson: readNullableDouble)
  final double? dropoffLongitude;
  @override
  @JsonKey(readValue: _readDistanceKm, fromJson: readNullableDouble)
  final double? distanceKm;
  @override
  @JsonKey(readValue: _readDurationMinutes, fromJson: readNullableDouble)
  final double? durationMinutes;
  @override
  @JsonKey(readValue: _readFareAmount)
  final int? fareAmount;
  @override
  @JsonKey(readValue: _readDriverRating, fromJson: readNullableDouble)
  final double? driverRating;
  @override
  @JsonKey(readValue: _readCreatedAt, fromJson: readNullableUtcDateTime)
  final DateTime? createdAt;
  @override
  @JsonKey(readValue: _readArrivedAt, fromJson: readNullableUtcDateTime)
  final DateTime? arrivedAt;
  @override
  @JsonKey(readValue: _readWaitingUntil, fromJson: readNullableUtcDateTime)
  final DateTime? waitingUntil;
  @override
  @JsonKey(readValue: _readPaymentStatus, fromJson: readLowerTrimmedNonEmpty)
  final String? paymentStatus;
  @override
  @JsonKey(readValue: _readCashReceivedAt, fromJson: readNullableUtcDateTime)
  final DateTime? cashReceivedAt;
  @override
  @JsonKey(readValue: _readCashOutcome, fromJson: readLowerTrimmedNonEmpty)
  final String? cashOutcome;
  @override
  @JsonKey(readValue: _readCashReceivedAmount, fromJson: readRoundedInt)
  final int? cashReceivedAmount;
  @override
  @JsonKey(readValue: _readCashChangeAmount, fromJson: readRoundedInt)
  final int? cashChangeAmount;
  @override
  @JsonKey(readValue: _readCompletedAt, fromJson: readNullableUtcDateTime)
  final DateTime? completedAt;
  @override
  @JsonKey(readValue: _readCashSettled)
  final bool cashSettled;

  /// Create a copy of RideSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RideSnapshotCopyWith<_RideSnapshot> get copyWith =>
      __$RideSnapshotCopyWithImpl<_RideSnapshot>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RideSnapshot &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.bookingReference, bookingReference) ||
                other.bookingReference == bookingReference) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.pickupName, pickupName) ||
                other.pickupName == pickupName) &&
            (identical(other.dropoffName, dropoffName) ||
                other.dropoffName == dropoffName) &&
            (identical(other.passengerId, passengerId) ||
                other.passengerId == passengerId) &&
            (identical(other.passengerName, passengerName) ||
                other.passengerName == passengerName) &&
            (identical(other.passengerCount, passengerCount) ||
                other.passengerCount == passengerCount) &&
            (identical(other.driverId, driverId) ||
                other.driverId == driverId) &&
            (identical(other.driverName, driverName) ||
                other.driverName == driverName) &&
            (identical(other.vehicleType, vehicleType) ||
                other.vehicleType == vehicleType) &&
            (identical(other.plateNumber, plateNumber) ||
                other.plateNumber == plateNumber) &&
            (identical(other.pickupLatitude, pickupLatitude) ||
                other.pickupLatitude == pickupLatitude) &&
            (identical(other.pickupLongitude, pickupLongitude) ||
                other.pickupLongitude == pickupLongitude) &&
            (identical(other.dropoffLatitude, dropoffLatitude) ||
                other.dropoffLatitude == dropoffLatitude) &&
            (identical(other.dropoffLongitude, dropoffLongitude) ||
                other.dropoffLongitude == dropoffLongitude) &&
            (identical(other.distanceKm, distanceKm) ||
                other.distanceKm == distanceKm) &&
            (identical(other.durationMinutes, durationMinutes) ||
                other.durationMinutes == durationMinutes) &&
            (identical(other.fareAmount, fareAmount) ||
                other.fareAmount == fareAmount) &&
            (identical(other.driverRating, driverRating) ||
                other.driverRating == driverRating) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.arrivedAt, arrivedAt) ||
                other.arrivedAt == arrivedAt) &&
            (identical(other.waitingUntil, waitingUntil) ||
                other.waitingUntil == waitingUntil) &&
            (identical(other.paymentStatus, paymentStatus) ||
                other.paymentStatus == paymentStatus) &&
            (identical(other.cashReceivedAt, cashReceivedAt) ||
                other.cashReceivedAt == cashReceivedAt) &&
            (identical(other.cashOutcome, cashOutcome) ||
                other.cashOutcome == cashOutcome) &&
            (identical(other.cashReceivedAmount, cashReceivedAmount) ||
                other.cashReceivedAmount == cashReceivedAmount) &&
            (identical(other.cashChangeAmount, cashChangeAmount) ||
                other.cashChangeAmount == cashChangeAmount) &&
            (identical(other.completedAt, completedAt) ||
                other.completedAt == completedAt) &&
            (identical(other.cashSettled, cashSettled) ||
                other.cashSettled == cashSettled));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hashAll([
      runtimeType,
      id,
      bookingReference,
      status,
      pickupName,
      dropoffName,
      passengerId,
      passengerName,
      passengerCount,
      driverId,
      driverName,
      vehicleType,
      plateNumber,
      pickupLatitude,
      pickupLongitude,
      dropoffLatitude,
      dropoffLongitude,
      distanceKm,
      durationMinutes,
      fareAmount,
      driverRating,
      createdAt,
      arrivedAt,
      waitingUntil,
      paymentStatus,
      cashReceivedAt,
      cashOutcome,
      cashReceivedAmount,
      cashChangeAmount,
      completedAt,
      cashSettled,
    ]);
  }

  @override
  String toString() {
    return 'RideSnapshot(id: $id, bookingReference: $bookingReference, status: $status, pickupName: $pickupName, dropoffName: $dropoffName, passengerId: $passengerId, passengerName: $passengerName, passengerCount: $passengerCount, driverId: $driverId, driverName: $driverName, vehicleType: $vehicleType, plateNumber: $plateNumber, pickupLatitude: $pickupLatitude, pickupLongitude: $pickupLongitude, dropoffLatitude: $dropoffLatitude, dropoffLongitude: $dropoffLongitude, distanceKm: $distanceKm, durationMinutes: $durationMinutes, fareAmount: $fareAmount, driverRating: $driverRating, createdAt: $createdAt, arrivedAt: $arrivedAt, waitingUntil: $waitingUntil, paymentStatus: $paymentStatus, cashReceivedAt: $cashReceivedAt, cashOutcome: $cashOutcome, cashReceivedAmount: $cashReceivedAmount, cashChangeAmount: $cashChangeAmount, completedAt: $completedAt, cashSettled: $cashSettled)';
  }
}

/// @nodoc
abstract mixin class _$RideSnapshotCopyWith<$Res>
    implements $RideSnapshotCopyWith<$Res> {
  factory _$RideSnapshotCopyWith(
    _RideSnapshot value,
    $Res Function(_RideSnapshot) _then,
  ) = __$RideSnapshotCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(fromJson: readTrimmedString) String id,
    @JsonKey(readValue: _readBookingReference, fromJson: readTrimmedString)
    String bookingReference,
    @JsonKey(fromJson: _readStatus) String status,
    @JsonKey(readValue: _readPickupName, fromJson: _readPickupLabel)
    String pickupName,
    @JsonKey(readValue: _readDropoffName, fromJson: _readDropoffLabel)
    String dropoffName,
    @JsonKey(readValue: _readPassengerId, fromJson: readTrimmedNonEmpty)
    String? passengerId,
    @JsonKey(readValue: _readPassengerName, fromJson: readTrimmedNonEmpty)
    String? passengerName,
    @JsonKey(readValue: _readPassengerCount, fromJson: passengerCountOrOne)
    int passengerCount,
    @JsonKey(readValue: _readDriverId, fromJson: readTrimmedNonEmpty)
    String? driverId,
    @JsonKey(readValue: _readDriverName, fromJson: readTrimmedNonEmpty)
    String? driverName,
    @JsonKey(readValue: _readVehicleType, fromJson: readTrimmedNonEmpty)
    String? vehicleType,
    @JsonKey(readValue: _readPlateNumber, fromJson: readTrimmedNonEmpty)
    String? plateNumber,
    @JsonKey(readValue: _readPickupLatitude, fromJson: readNullableDouble)
    double? pickupLatitude,
    @JsonKey(readValue: _readPickupLongitude, fromJson: readNullableDouble)
    double? pickupLongitude,
    @JsonKey(readValue: _readDropoffLatitude, fromJson: readNullableDouble)
    double? dropoffLatitude,
    @JsonKey(readValue: _readDropoffLongitude, fromJson: readNullableDouble)
    double? dropoffLongitude,
    @JsonKey(readValue: _readDistanceKm, fromJson: readNullableDouble)
    double? distanceKm,
    @JsonKey(readValue: _readDurationMinutes, fromJson: readNullableDouble)
    double? durationMinutes,
    @JsonKey(readValue: _readFareAmount) int? fareAmount,
    @JsonKey(readValue: _readDriverRating, fromJson: readNullableDouble)
    double? driverRating,
    @JsonKey(readValue: _readCreatedAt, fromJson: readNullableUtcDateTime)
    DateTime? createdAt,
    @JsonKey(readValue: _readArrivedAt, fromJson: readNullableUtcDateTime)
    DateTime? arrivedAt,
    @JsonKey(readValue: _readWaitingUntil, fromJson: readNullableUtcDateTime)
    DateTime? waitingUntil,
    @JsonKey(readValue: _readPaymentStatus, fromJson: readLowerTrimmedNonEmpty)
    String? paymentStatus,
    @JsonKey(readValue: _readCashReceivedAt, fromJson: readNullableUtcDateTime)
    DateTime? cashReceivedAt,
    @JsonKey(readValue: _readCashOutcome, fromJson: readLowerTrimmedNonEmpty)
    String? cashOutcome,
    @JsonKey(readValue: _readCashReceivedAmount, fromJson: readRoundedInt)
    int? cashReceivedAmount,
    @JsonKey(readValue: _readCashChangeAmount, fromJson: readRoundedInt)
    int? cashChangeAmount,
    @JsonKey(readValue: _readCompletedAt, fromJson: readNullableUtcDateTime)
    DateTime? completedAt,
    @JsonKey(readValue: _readCashSettled) bool cashSettled,
  });
}

/// @nodoc
class __$RideSnapshotCopyWithImpl<$Res>
    implements _$RideSnapshotCopyWith<$Res> {
  __$RideSnapshotCopyWithImpl(this._self, this._then);

  final _RideSnapshot _self;
  final $Res Function(_RideSnapshot) _then;

  /// Create a copy of RideSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? bookingReference = null,
    Object? status = null,
    Object? pickupName = null,
    Object? dropoffName = null,
    Object? passengerId = freezed,
    Object? passengerName = freezed,
    Object? passengerCount = null,
    Object? driverId = freezed,
    Object? driverName = freezed,
    Object? vehicleType = freezed,
    Object? plateNumber = freezed,
    Object? pickupLatitude = freezed,
    Object? pickupLongitude = freezed,
    Object? dropoffLatitude = freezed,
    Object? dropoffLongitude = freezed,
    Object? distanceKm = freezed,
    Object? durationMinutes = freezed,
    Object? fareAmount = freezed,
    Object? driverRating = freezed,
    Object? createdAt = freezed,
    Object? arrivedAt = freezed,
    Object? waitingUntil = freezed,
    Object? paymentStatus = freezed,
    Object? cashReceivedAt = freezed,
    Object? cashOutcome = freezed,
    Object? cashReceivedAmount = freezed,
    Object? cashChangeAmount = freezed,
    Object? completedAt = freezed,
    Object? cashSettled = null,
  }) {
    return _then(
      _RideSnapshot(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        bookingReference: null == bookingReference
            ? _self.bookingReference
            : bookingReference // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        pickupName: null == pickupName
            ? _self.pickupName
            : pickupName // ignore: cast_nullable_to_non_nullable
                  as String,
        dropoffName: null == dropoffName
            ? _self.dropoffName
            : dropoffName // ignore: cast_nullable_to_non_nullable
                  as String,
        passengerId: freezed == passengerId
            ? _self.passengerId
            : passengerId // ignore: cast_nullable_to_non_nullable
                  as String?,
        passengerName: freezed == passengerName
            ? _self.passengerName
            : passengerName // ignore: cast_nullable_to_non_nullable
                  as String?,
        passengerCount: null == passengerCount
            ? _self.passengerCount
            : passengerCount // ignore: cast_nullable_to_non_nullable
                  as int,
        driverId: freezed == driverId
            ? _self.driverId
            : driverId // ignore: cast_nullable_to_non_nullable
                  as String?,
        driverName: freezed == driverName
            ? _self.driverName
            : driverName // ignore: cast_nullable_to_non_nullable
                  as String?,
        vehicleType: freezed == vehicleType
            ? _self.vehicleType
            : vehicleType // ignore: cast_nullable_to_non_nullable
                  as String?,
        plateNumber: freezed == plateNumber
            ? _self.plateNumber
            : plateNumber // ignore: cast_nullable_to_non_nullable
                  as String?,
        pickupLatitude: freezed == pickupLatitude
            ? _self.pickupLatitude
            : pickupLatitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        pickupLongitude: freezed == pickupLongitude
            ? _self.pickupLongitude
            : pickupLongitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        dropoffLatitude: freezed == dropoffLatitude
            ? _self.dropoffLatitude
            : dropoffLatitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        dropoffLongitude: freezed == dropoffLongitude
            ? _self.dropoffLongitude
            : dropoffLongitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        distanceKm: freezed == distanceKm
            ? _self.distanceKm
            : distanceKm // ignore: cast_nullable_to_non_nullable
                  as double?,
        durationMinutes: freezed == durationMinutes
            ? _self.durationMinutes
            : durationMinutes // ignore: cast_nullable_to_non_nullable
                  as double?,
        fareAmount: freezed == fareAmount
            ? _self.fareAmount
            : fareAmount // ignore: cast_nullable_to_non_nullable
                  as int?,
        driverRating: freezed == driverRating
            ? _self.driverRating
            : driverRating // ignore: cast_nullable_to_non_nullable
                  as double?,
        createdAt: freezed == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        arrivedAt: freezed == arrivedAt
            ? _self.arrivedAt
            : arrivedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        waitingUntil: freezed == waitingUntil
            ? _self.waitingUntil
            : waitingUntil // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        paymentStatus: freezed == paymentStatus
            ? _self.paymentStatus
            : paymentStatus // ignore: cast_nullable_to_non_nullable
                  as String?,
        cashReceivedAt: freezed == cashReceivedAt
            ? _self.cashReceivedAt
            : cashReceivedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        cashOutcome: freezed == cashOutcome
            ? _self.cashOutcome
            : cashOutcome // ignore: cast_nullable_to_non_nullable
                  as String?,
        cashReceivedAmount: freezed == cashReceivedAmount
            ? _self.cashReceivedAmount
            : cashReceivedAmount // ignore: cast_nullable_to_non_nullable
                  as int?,
        cashChangeAmount: freezed == cashChangeAmount
            ? _self.cashChangeAmount
            : cashChangeAmount // ignore: cast_nullable_to_non_nullable
                  as int?,
        completedAt: freezed == completedAt
            ? _self.completedAt
            : completedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        cashSettled: null == cashSettled
            ? _self.cashSettled
            : cashSettled // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}
