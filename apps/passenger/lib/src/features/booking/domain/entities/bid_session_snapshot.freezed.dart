// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bid_session_snapshot.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BidSessionSnapshot {
  @JsonKey(fromJson: _trimmedText)
  String get id;
  @JsonKey(readValue: _readBookingReference, fromJson: _trimmedText)
  String get bookingReference;
  @JsonKey(fromJson: _status)
  String get status;
  @JsonKey(readValue: _readExpiresAt, fromJson: _utcTime)
  DateTime? get expiresAt;
  @JsonKey(readValue: _readCreatedAt, fromJson: _utcTime)
  DateTime? get createdAt;
  @JsonKey(readValue: _readPickupLatitude, fromJson: _nullableDouble)
  double? get pickupLatitude;
  @JsonKey(readValue: _readPickupLongitude, fromJson: _nullableDouble)
  double? get pickupLongitude;
  @JsonKey(readValue: _readPickupName, fromJson: _nullableString)
  String? get pickupName;
  @JsonKey(readValue: _readDropoffLatitude, fromJson: _nullableDouble)
  double? get dropoffLatitude;
  @JsonKey(readValue: _readDropoffLongitude, fromJson: _nullableDouble)
  double? get dropoffLongitude;
  @JsonKey(readValue: _readDropoffName, fromJson: _nullableString)
  String? get dropoffName;
  @JsonKey(readValue: _readDistanceKm, fromJson: _nullableDouble)
  double? get distanceKm;
  @JsonKey(readValue: _readDurationMinutes, fromJson: _nullableDouble)
  double? get durationMinutes;
  @JsonKey(readValue: _readOfferedFare, fromJson: _integer)
  int? get offeredFareAmount;
  @JsonKey(readValue: _readCustomFare, fromJson: _integer)
  int? get customFareAmount;
  @JsonKey(readValue: _readPassengerNote, fromJson: _trimmedText)
  String get passengerNote;
  @JsonKey(readValue: _readFareDiscount, fromJson: FareDiscount.fromWire)
  FareDiscount get fareDiscount;
  @JsonKey(readValue: _readPassengerCount, fromJson: passengerCountOrOne)
  int get passengerCount;
  @JsonKey(readValue: _readTargetDriverId, fromJson: _nullableString)
  String? get targetDriverId;
  @JsonKey(readValue: _readAcceptedDriverId, fromJson: _nullableString)
  String? get acceptedDriverId;
  @JsonKey(readValue: _readRideId, fromJson: _nullableString)
  String? get rideId;

  /// Create a copy of BidSessionSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $BidSessionSnapshotCopyWith<BidSessionSnapshot> get copyWith =>
      _$BidSessionSnapshotCopyWithImpl<BidSessionSnapshot>(
        this as BidSessionSnapshot,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as BidSessionSnapshot;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is BidSessionSnapshot &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.bookingReference, _this.bookingReference) ||
                other.bookingReference == _this.bookingReference) &&
            (identical(other.status, _this.status) ||
                other.status == _this.status) &&
            (identical(other.expiresAt, _this.expiresAt) ||
                other.expiresAt == _this.expiresAt) &&
            (identical(other.createdAt, _this.createdAt) ||
                other.createdAt == _this.createdAt) &&
            (identical(other.pickupLatitude, _this.pickupLatitude) ||
                other.pickupLatitude == _this.pickupLatitude) &&
            (identical(other.pickupLongitude, _this.pickupLongitude) ||
                other.pickupLongitude == _this.pickupLongitude) &&
            (identical(other.pickupName, _this.pickupName) ||
                other.pickupName == _this.pickupName) &&
            (identical(other.dropoffLatitude, _this.dropoffLatitude) ||
                other.dropoffLatitude == _this.dropoffLatitude) &&
            (identical(other.dropoffLongitude, _this.dropoffLongitude) ||
                other.dropoffLongitude == _this.dropoffLongitude) &&
            (identical(other.dropoffName, _this.dropoffName) ||
                other.dropoffName == _this.dropoffName) &&
            (identical(other.distanceKm, _this.distanceKm) ||
                other.distanceKm == _this.distanceKm) &&
            (identical(other.durationMinutes, _this.durationMinutes) ||
                other.durationMinutes == _this.durationMinutes) &&
            (identical(other.offeredFareAmount, _this.offeredFareAmount) ||
                other.offeredFareAmount == _this.offeredFareAmount) &&
            (identical(other.customFareAmount, _this.customFareAmount) ||
                other.customFareAmount == _this.customFareAmount) &&
            (identical(other.passengerNote, _this.passengerNote) ||
                other.passengerNote == _this.passengerNote) &&
            (identical(other.fareDiscount, _this.fareDiscount) ||
                other.fareDiscount == _this.fareDiscount) &&
            (identical(other.passengerCount, _this.passengerCount) ||
                other.passengerCount == _this.passengerCount) &&
            (identical(other.targetDriverId, _this.targetDriverId) ||
                other.targetDriverId == _this.targetDriverId) &&
            (identical(other.acceptedDriverId, _this.acceptedDriverId) ||
                other.acceptedDriverId == _this.acceptedDriverId) &&
            (identical(other.rideId, _this.rideId) ||
                other.rideId == _this.rideId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as BidSessionSnapshot;
    return Object.hashAll([
      runtimeType,
      _this.id,
      _this.bookingReference,
      _this.status,
      _this.expiresAt,
      _this.createdAt,
      _this.pickupLatitude,
      _this.pickupLongitude,
      _this.pickupName,
      _this.dropoffLatitude,
      _this.dropoffLongitude,
      _this.dropoffName,
      _this.distanceKm,
      _this.durationMinutes,
      _this.offeredFareAmount,
      _this.customFareAmount,
      _this.passengerNote,
      _this.fareDiscount,
      _this.passengerCount,
      _this.targetDriverId,
      _this.acceptedDriverId,
      _this.rideId,
    ]);
  }

  @override
  String toString() {
    final _this = this as BidSessionSnapshot;
    return 'BidSessionSnapshot(id: ${_this.id}, bookingReference: ${_this.bookingReference}, status: ${_this.status}, expiresAt: ${_this.expiresAt}, createdAt: ${_this.createdAt}, pickupLatitude: ${_this.pickupLatitude}, pickupLongitude: ${_this.pickupLongitude}, pickupName: ${_this.pickupName}, dropoffLatitude: ${_this.dropoffLatitude}, dropoffLongitude: ${_this.dropoffLongitude}, dropoffName: ${_this.dropoffName}, distanceKm: ${_this.distanceKm}, durationMinutes: ${_this.durationMinutes}, offeredFareAmount: ${_this.offeredFareAmount}, customFareAmount: ${_this.customFareAmount}, passengerNote: ${_this.passengerNote}, fareDiscount: ${_this.fareDiscount}, passengerCount: ${_this.passengerCount}, targetDriverId: ${_this.targetDriverId}, acceptedDriverId: ${_this.acceptedDriverId}, rideId: ${_this.rideId})';
  }
}

/// @nodoc
abstract mixin class $BidSessionSnapshotCopyWith<$Res> {
  factory $BidSessionSnapshotCopyWith(
    BidSessionSnapshot value,
    $Res Function(BidSessionSnapshot) _then,
  ) = _$BidSessionSnapshotCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(fromJson: _trimmedText) String id,
    @JsonKey(readValue: _readBookingReference, fromJson: _trimmedText)
    String bookingReference,
    @JsonKey(fromJson: _status) String status,
    @JsonKey(readValue: _readExpiresAt, fromJson: _utcTime) DateTime? expiresAt,
    @JsonKey(readValue: _readCreatedAt, fromJson: _utcTime) DateTime? createdAt,
    @JsonKey(readValue: _readPickupLatitude, fromJson: _nullableDouble)
    double? pickupLatitude,
    @JsonKey(readValue: _readPickupLongitude, fromJson: _nullableDouble)
    double? pickupLongitude,
    @JsonKey(readValue: _readPickupName, fromJson: _nullableString)
    String? pickupName,
    @JsonKey(readValue: _readDropoffLatitude, fromJson: _nullableDouble)
    double? dropoffLatitude,
    @JsonKey(readValue: _readDropoffLongitude, fromJson: _nullableDouble)
    double? dropoffLongitude,
    @JsonKey(readValue: _readDropoffName, fromJson: _nullableString)
    String? dropoffName,
    @JsonKey(readValue: _readDistanceKm, fromJson: _nullableDouble)
    double? distanceKm,
    @JsonKey(readValue: _readDurationMinutes, fromJson: _nullableDouble)
    double? durationMinutes,
    @JsonKey(readValue: _readOfferedFare, fromJson: _integer)
    int? offeredFareAmount,
    @JsonKey(readValue: _readCustomFare, fromJson: _integer)
    int? customFareAmount,
    @JsonKey(readValue: _readPassengerNote, fromJson: _trimmedText)
    String passengerNote,
    @JsonKey(readValue: _readFareDiscount, fromJson: FareDiscount.fromWire)
    FareDiscount fareDiscount,
    @JsonKey(readValue: _readPassengerCount, fromJson: passengerCountOrOne)
    int passengerCount,
    @JsonKey(readValue: _readTargetDriverId, fromJson: _nullableString)
    String? targetDriverId,
    @JsonKey(readValue: _readAcceptedDriverId, fromJson: _nullableString)
    String? acceptedDriverId,
    @JsonKey(readValue: _readRideId, fromJson: _nullableString) String? rideId,
  });
}

/// @nodoc
class _$BidSessionSnapshotCopyWithImpl<$Res>
    implements $BidSessionSnapshotCopyWith<$Res> {
  _$BidSessionSnapshotCopyWithImpl(this._self, this._then);

  final BidSessionSnapshot _self;
  final $Res Function(BidSessionSnapshot) _then;

  /// Create a copy of BidSessionSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? bookingReference = null,
    Object? status = null,
    Object? expiresAt = freezed,
    Object? createdAt = freezed,
    Object? pickupLatitude = freezed,
    Object? pickupLongitude = freezed,
    Object? pickupName = freezed,
    Object? dropoffLatitude = freezed,
    Object? dropoffLongitude = freezed,
    Object? dropoffName = freezed,
    Object? distanceKm = freezed,
    Object? durationMinutes = freezed,
    Object? offeredFareAmount = freezed,
    Object? customFareAmount = freezed,
    Object? passengerNote = null,
    Object? fareDiscount = null,
    Object? passengerCount = null,
    Object? targetDriverId = freezed,
    Object? acceptedDriverId = freezed,
    Object? rideId = freezed,
  }) {
    return _then(
      BidSessionSnapshot(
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
        expiresAt: freezed == expiresAt
            ? _self.expiresAt
            : expiresAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        createdAt: freezed == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        pickupLatitude: freezed == pickupLatitude
            ? _self.pickupLatitude
            : pickupLatitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        pickupLongitude: freezed == pickupLongitude
            ? _self.pickupLongitude
            : pickupLongitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        pickupName: freezed == pickupName
            ? _self.pickupName
            : pickupName // ignore: cast_nullable_to_non_nullable
                  as String?,
        dropoffLatitude: freezed == dropoffLatitude
            ? _self.dropoffLatitude
            : dropoffLatitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        dropoffLongitude: freezed == dropoffLongitude
            ? _self.dropoffLongitude
            : dropoffLongitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        dropoffName: freezed == dropoffName
            ? _self.dropoffName
            : dropoffName // ignore: cast_nullable_to_non_nullable
                  as String?,
        distanceKm: freezed == distanceKm
            ? _self.distanceKm
            : distanceKm // ignore: cast_nullable_to_non_nullable
                  as double?,
        durationMinutes: freezed == durationMinutes
            ? _self.durationMinutes
            : durationMinutes // ignore: cast_nullable_to_non_nullable
                  as double?,
        offeredFareAmount: freezed == offeredFareAmount
            ? _self.offeredFareAmount
            : offeredFareAmount // ignore: cast_nullable_to_non_nullable
                  as int?,
        customFareAmount: freezed == customFareAmount
            ? _self.customFareAmount
            : customFareAmount // ignore: cast_nullable_to_non_nullable
                  as int?,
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
        targetDriverId: freezed == targetDriverId
            ? _self.targetDriverId
            : targetDriverId // ignore: cast_nullable_to_non_nullable
                  as String?,
        acceptedDriverId: freezed == acceptedDriverId
            ? _self.acceptedDriverId
            : acceptedDriverId // ignore: cast_nullable_to_non_nullable
                  as String?,
        rideId: freezed == rideId
            ? _self.rideId
            : rideId // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable(createToJson: false)
class _BidSessionSnapshot extends BidSessionSnapshot {
  const _BidSessionSnapshot({
    @JsonKey(fromJson: _trimmedText) required this.id,
    @JsonKey(readValue: _readBookingReference, fromJson: _trimmedText)
    this.bookingReference = '',
    @JsonKey(fromJson: _status) required this.status,
    @JsonKey(readValue: _readExpiresAt, fromJson: _utcTime)
    required this.expiresAt,
    @JsonKey(readValue: _readCreatedAt, fromJson: _utcTime) this.createdAt,
    @JsonKey(readValue: _readPickupLatitude, fromJson: _nullableDouble)
    this.pickupLatitude,
    @JsonKey(readValue: _readPickupLongitude, fromJson: _nullableDouble)
    this.pickupLongitude,
    @JsonKey(readValue: _readPickupName, fromJson: _nullableString)
    this.pickupName,
    @JsonKey(readValue: _readDropoffLatitude, fromJson: _nullableDouble)
    this.dropoffLatitude,
    @JsonKey(readValue: _readDropoffLongitude, fromJson: _nullableDouble)
    this.dropoffLongitude,
    @JsonKey(readValue: _readDropoffName, fromJson: _nullableString)
    this.dropoffName,
    @JsonKey(readValue: _readDistanceKm, fromJson: _nullableDouble)
    this.distanceKm,
    @JsonKey(readValue: _readDurationMinutes, fromJson: _nullableDouble)
    this.durationMinutes,
    @JsonKey(readValue: _readOfferedFare, fromJson: _integer)
    this.offeredFareAmount,
    @JsonKey(readValue: _readCustomFare, fromJson: _integer)
    this.customFareAmount,
    @JsonKey(readValue: _readPassengerNote, fromJson: _trimmedText)
    this.passengerNote = '',
    @JsonKey(readValue: _readFareDiscount, fromJson: FareDiscount.fromWire)
    this.fareDiscount = FareDiscount.none,
    @JsonKey(readValue: _readPassengerCount, fromJson: passengerCountOrOne)
    this.passengerCount = 1,
    @JsonKey(readValue: _readTargetDriverId, fromJson: _nullableString)
    this.targetDriverId,
    @JsonKey(readValue: _readAcceptedDriverId, fromJson: _nullableString)
    this.acceptedDriverId,
    @JsonKey(readValue: _readRideId, fromJson: _nullableString) this.rideId,
  }) : super._();
  factory _BidSessionSnapshot.fromJson(Map<String, dynamic> json) =>
      _$BidSessionSnapshotFromJson(json);

  @override
  @JsonKey(fromJson: _trimmedText)
  final String id;
  @override
  @JsonKey(readValue: _readBookingReference, fromJson: _trimmedText)
  final String bookingReference;
  @override
  @JsonKey(fromJson: _status)
  final String status;
  @override
  @JsonKey(readValue: _readExpiresAt, fromJson: _utcTime)
  final DateTime? expiresAt;
  @override
  @JsonKey(readValue: _readCreatedAt, fromJson: _utcTime)
  final DateTime? createdAt;
  @override
  @JsonKey(readValue: _readPickupLatitude, fromJson: _nullableDouble)
  final double? pickupLatitude;
  @override
  @JsonKey(readValue: _readPickupLongitude, fromJson: _nullableDouble)
  final double? pickupLongitude;
  @override
  @JsonKey(readValue: _readPickupName, fromJson: _nullableString)
  final String? pickupName;
  @override
  @JsonKey(readValue: _readDropoffLatitude, fromJson: _nullableDouble)
  final double? dropoffLatitude;
  @override
  @JsonKey(readValue: _readDropoffLongitude, fromJson: _nullableDouble)
  final double? dropoffLongitude;
  @override
  @JsonKey(readValue: _readDropoffName, fromJson: _nullableString)
  final String? dropoffName;
  @override
  @JsonKey(readValue: _readDistanceKm, fromJson: _nullableDouble)
  final double? distanceKm;
  @override
  @JsonKey(readValue: _readDurationMinutes, fromJson: _nullableDouble)
  final double? durationMinutes;
  @override
  @JsonKey(readValue: _readOfferedFare, fromJson: _integer)
  final int? offeredFareAmount;
  @override
  @JsonKey(readValue: _readCustomFare, fromJson: _integer)
  final int? customFareAmount;
  @override
  @JsonKey(readValue: _readPassengerNote, fromJson: _trimmedText)
  final String passengerNote;
  @override
  @JsonKey(readValue: _readFareDiscount, fromJson: FareDiscount.fromWire)
  final FareDiscount fareDiscount;
  @override
  @JsonKey(readValue: _readPassengerCount, fromJson: passengerCountOrOne)
  final int passengerCount;
  @override
  @JsonKey(readValue: _readTargetDriverId, fromJson: _nullableString)
  final String? targetDriverId;
  @override
  @JsonKey(readValue: _readAcceptedDriverId, fromJson: _nullableString)
  final String? acceptedDriverId;
  @override
  @JsonKey(readValue: _readRideId, fromJson: _nullableString)
  final String? rideId;

  /// Create a copy of BidSessionSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$BidSessionSnapshotCopyWith<_BidSessionSnapshot> get copyWith =>
      __$BidSessionSnapshotCopyWithImpl<_BidSessionSnapshot>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _BidSessionSnapshot &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.bookingReference, bookingReference) ||
                other.bookingReference == bookingReference) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.expiresAt, expiresAt) ||
                other.expiresAt == expiresAt) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.pickupLatitude, pickupLatitude) ||
                other.pickupLatitude == pickupLatitude) &&
            (identical(other.pickupLongitude, pickupLongitude) ||
                other.pickupLongitude == pickupLongitude) &&
            (identical(other.pickupName, pickupName) ||
                other.pickupName == pickupName) &&
            (identical(other.dropoffLatitude, dropoffLatitude) ||
                other.dropoffLatitude == dropoffLatitude) &&
            (identical(other.dropoffLongitude, dropoffLongitude) ||
                other.dropoffLongitude == dropoffLongitude) &&
            (identical(other.dropoffName, dropoffName) ||
                other.dropoffName == dropoffName) &&
            (identical(other.distanceKm, distanceKm) ||
                other.distanceKm == distanceKm) &&
            (identical(other.durationMinutes, durationMinutes) ||
                other.durationMinutes == durationMinutes) &&
            (identical(other.offeredFareAmount, offeredFareAmount) ||
                other.offeredFareAmount == offeredFareAmount) &&
            (identical(other.customFareAmount, customFareAmount) ||
                other.customFareAmount == customFareAmount) &&
            (identical(other.passengerNote, passengerNote) ||
                other.passengerNote == passengerNote) &&
            (identical(other.fareDiscount, fareDiscount) ||
                other.fareDiscount == fareDiscount) &&
            (identical(other.passengerCount, passengerCount) ||
                other.passengerCount == passengerCount) &&
            (identical(other.targetDriverId, targetDriverId) ||
                other.targetDriverId == targetDriverId) &&
            (identical(other.acceptedDriverId, acceptedDriverId) ||
                other.acceptedDriverId == acceptedDriverId) &&
            (identical(other.rideId, rideId) || other.rideId == rideId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hashAll([
      runtimeType,
      id,
      bookingReference,
      status,
      expiresAt,
      createdAt,
      pickupLatitude,
      pickupLongitude,
      pickupName,
      dropoffLatitude,
      dropoffLongitude,
      dropoffName,
      distanceKm,
      durationMinutes,
      offeredFareAmount,
      customFareAmount,
      passengerNote,
      fareDiscount,
      passengerCount,
      targetDriverId,
      acceptedDriverId,
      rideId,
    ]);
  }

  @override
  String toString() {
    return 'BidSessionSnapshot(id: $id, bookingReference: $bookingReference, status: $status, expiresAt: $expiresAt, createdAt: $createdAt, pickupLatitude: $pickupLatitude, pickupLongitude: $pickupLongitude, pickupName: $pickupName, dropoffLatitude: $dropoffLatitude, dropoffLongitude: $dropoffLongitude, dropoffName: $dropoffName, distanceKm: $distanceKm, durationMinutes: $durationMinutes, offeredFareAmount: $offeredFareAmount, customFareAmount: $customFareAmount, passengerNote: $passengerNote, fareDiscount: $fareDiscount, passengerCount: $passengerCount, targetDriverId: $targetDriverId, acceptedDriverId: $acceptedDriverId, rideId: $rideId)';
  }
}

/// @nodoc
abstract mixin class _$BidSessionSnapshotCopyWith<$Res>
    implements $BidSessionSnapshotCopyWith<$Res> {
  factory _$BidSessionSnapshotCopyWith(
    _BidSessionSnapshot value,
    $Res Function(_BidSessionSnapshot) _then,
  ) = __$BidSessionSnapshotCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(fromJson: _trimmedText) String id,
    @JsonKey(readValue: _readBookingReference, fromJson: _trimmedText)
    String bookingReference,
    @JsonKey(fromJson: _status) String status,
    @JsonKey(readValue: _readExpiresAt, fromJson: _utcTime) DateTime? expiresAt,
    @JsonKey(readValue: _readCreatedAt, fromJson: _utcTime) DateTime? createdAt,
    @JsonKey(readValue: _readPickupLatitude, fromJson: _nullableDouble)
    double? pickupLatitude,
    @JsonKey(readValue: _readPickupLongitude, fromJson: _nullableDouble)
    double? pickupLongitude,
    @JsonKey(readValue: _readPickupName, fromJson: _nullableString)
    String? pickupName,
    @JsonKey(readValue: _readDropoffLatitude, fromJson: _nullableDouble)
    double? dropoffLatitude,
    @JsonKey(readValue: _readDropoffLongitude, fromJson: _nullableDouble)
    double? dropoffLongitude,
    @JsonKey(readValue: _readDropoffName, fromJson: _nullableString)
    String? dropoffName,
    @JsonKey(readValue: _readDistanceKm, fromJson: _nullableDouble)
    double? distanceKm,
    @JsonKey(readValue: _readDurationMinutes, fromJson: _nullableDouble)
    double? durationMinutes,
    @JsonKey(readValue: _readOfferedFare, fromJson: _integer)
    int? offeredFareAmount,
    @JsonKey(readValue: _readCustomFare, fromJson: _integer)
    int? customFareAmount,
    @JsonKey(readValue: _readPassengerNote, fromJson: _trimmedText)
    String passengerNote,
    @JsonKey(readValue: _readFareDiscount, fromJson: FareDiscount.fromWire)
    FareDiscount fareDiscount,
    @JsonKey(readValue: _readPassengerCount, fromJson: passengerCountOrOne)
    int passengerCount,
    @JsonKey(readValue: _readTargetDriverId, fromJson: _nullableString)
    String? targetDriverId,
    @JsonKey(readValue: _readAcceptedDriverId, fromJson: _nullableString)
    String? acceptedDriverId,
    @JsonKey(readValue: _readRideId, fromJson: _nullableString) String? rideId,
  });
}

/// @nodoc
class __$BidSessionSnapshotCopyWithImpl<$Res>
    implements _$BidSessionSnapshotCopyWith<$Res> {
  __$BidSessionSnapshotCopyWithImpl(this._self, this._then);

  final _BidSessionSnapshot _self;
  final $Res Function(_BidSessionSnapshot) _then;

  /// Create a copy of BidSessionSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? bookingReference = null,
    Object? status = null,
    Object? expiresAt = freezed,
    Object? createdAt = freezed,
    Object? pickupLatitude = freezed,
    Object? pickupLongitude = freezed,
    Object? pickupName = freezed,
    Object? dropoffLatitude = freezed,
    Object? dropoffLongitude = freezed,
    Object? dropoffName = freezed,
    Object? distanceKm = freezed,
    Object? durationMinutes = freezed,
    Object? offeredFareAmount = freezed,
    Object? customFareAmount = freezed,
    Object? passengerNote = null,
    Object? fareDiscount = null,
    Object? passengerCount = null,
    Object? targetDriverId = freezed,
    Object? acceptedDriverId = freezed,
    Object? rideId = freezed,
  }) {
    return _then(
      _BidSessionSnapshot(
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
        expiresAt: freezed == expiresAt
            ? _self.expiresAt
            : expiresAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        createdAt: freezed == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        pickupLatitude: freezed == pickupLatitude
            ? _self.pickupLatitude
            : pickupLatitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        pickupLongitude: freezed == pickupLongitude
            ? _self.pickupLongitude
            : pickupLongitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        pickupName: freezed == pickupName
            ? _self.pickupName
            : pickupName // ignore: cast_nullable_to_non_nullable
                  as String?,
        dropoffLatitude: freezed == dropoffLatitude
            ? _self.dropoffLatitude
            : dropoffLatitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        dropoffLongitude: freezed == dropoffLongitude
            ? _self.dropoffLongitude
            : dropoffLongitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        dropoffName: freezed == dropoffName
            ? _self.dropoffName
            : dropoffName // ignore: cast_nullable_to_non_nullable
                  as String?,
        distanceKm: freezed == distanceKm
            ? _self.distanceKm
            : distanceKm // ignore: cast_nullable_to_non_nullable
                  as double?,
        durationMinutes: freezed == durationMinutes
            ? _self.durationMinutes
            : durationMinutes // ignore: cast_nullable_to_non_nullable
                  as double?,
        offeredFareAmount: freezed == offeredFareAmount
            ? _self.offeredFareAmount
            : offeredFareAmount // ignore: cast_nullable_to_non_nullable
                  as int?,
        customFareAmount: freezed == customFareAmount
            ? _self.customFareAmount
            : customFareAmount // ignore: cast_nullable_to_non_nullable
                  as int?,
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
        targetDriverId: freezed == targetDriverId
            ? _self.targetDriverId
            : targetDriverId // ignore: cast_nullable_to_non_nullable
                  as String?,
        acceptedDriverId: freezed == acceptedDriverId
            ? _self.acceptedDriverId
            : acceptedDriverId // ignore: cast_nullable_to_non_nullable
                  as String?,
        rideId: freezed == rideId
            ? _self.rideId
            : rideId // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}
