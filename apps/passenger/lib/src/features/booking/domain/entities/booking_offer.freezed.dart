// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'booking_offer.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BookingOffer {
  @JsonKey(readValue: _readOfferId, fromJson: _trimmedText)
  String get offerId;
  @JsonKey(name: 'session_id', fromJson: _trimmedText)
  String get sessionId;
  @JsonKey(name: 'driver_id', fromJson: _trimmedText)
  String get driverId;
  @JsonKey(name: 'driver_name', fromJson: _trimmedText)
  String get driverName;
  @JsonKey(name: 'vehicle_type', fromJson: _trimmedText)
  String get vehicleType;
  @JsonKey(name: 'plate_number', fromJson: _trimmedText)
  String get plateNumber;
  @JsonKey(fromJson: _status)
  String get status;
  @JsonKey(name: 'proposed_fare', fromJson: _roundedFare)
  int get proposedFareAmount;
  @JsonKey(name: 'driver_rating', fromJson: SafeParse.toNullableDouble)
  double? get driverRating;

  /// Create a copy of BookingOffer
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $BookingOfferCopyWith<BookingOffer> get copyWith =>
      _$BookingOfferCopyWithImpl<BookingOffer>(
        this as BookingOffer,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as BookingOffer;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is BookingOffer &&
            (identical(other.offerId, _this.offerId) ||
                other.offerId == _this.offerId) &&
            (identical(other.sessionId, _this.sessionId) ||
                other.sessionId == _this.sessionId) &&
            (identical(other.driverId, _this.driverId) ||
                other.driverId == _this.driverId) &&
            (identical(other.driverName, _this.driverName) ||
                other.driverName == _this.driverName) &&
            (identical(other.vehicleType, _this.vehicleType) ||
                other.vehicleType == _this.vehicleType) &&
            (identical(other.plateNumber, _this.plateNumber) ||
                other.plateNumber == _this.plateNumber) &&
            (identical(other.status, _this.status) ||
                other.status == _this.status) &&
            (identical(other.proposedFareAmount, _this.proposedFareAmount) ||
                other.proposedFareAmount == _this.proposedFareAmount) &&
            (identical(other.driverRating, _this.driverRating) ||
                other.driverRating == _this.driverRating));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as BookingOffer;
    return Object.hash(
      runtimeType,
      _this.offerId,
      _this.sessionId,
      _this.driverId,
      _this.driverName,
      _this.vehicleType,
      _this.plateNumber,
      _this.status,
      _this.proposedFareAmount,
      _this.driverRating,
    );
  }

  @override
  String toString() {
    final _this = this as BookingOffer;
    return 'BookingOffer(offerId: ${_this.offerId}, sessionId: ${_this.sessionId}, driverId: ${_this.driverId}, driverName: ${_this.driverName}, vehicleType: ${_this.vehicleType}, plateNumber: ${_this.plateNumber}, status: ${_this.status}, proposedFareAmount: ${_this.proposedFareAmount}, driverRating: ${_this.driverRating})';
  }
}

/// @nodoc
abstract mixin class $BookingOfferCopyWith<$Res> {
  factory $BookingOfferCopyWith(
    BookingOffer value,
    $Res Function(BookingOffer) _then,
  ) = _$BookingOfferCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(readValue: _readOfferId, fromJson: _trimmedText) String offerId,
    @JsonKey(name: 'session_id', fromJson: _trimmedText) String sessionId,
    @JsonKey(name: 'driver_id', fromJson: _trimmedText) String driverId,
    @JsonKey(name: 'driver_name', fromJson: _trimmedText) String driverName,
    @JsonKey(name: 'vehicle_type', fromJson: _trimmedText) String vehicleType,
    @JsonKey(name: 'plate_number', fromJson: _trimmedText) String plateNumber,
    @JsonKey(fromJson: _status) String status,
    @JsonKey(name: 'proposed_fare', fromJson: _roundedFare)
    int proposedFareAmount,
    @JsonKey(name: 'driver_rating', fromJson: SafeParse.toNullableDouble)
    double? driverRating,
  });
}

/// @nodoc
class _$BookingOfferCopyWithImpl<$Res> implements $BookingOfferCopyWith<$Res> {
  _$BookingOfferCopyWithImpl(this._self, this._then);

  final BookingOffer _self;
  final $Res Function(BookingOffer) _then;

  /// Create a copy of BookingOffer
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? offerId = null,
    Object? sessionId = null,
    Object? driverId = null,
    Object? driverName = null,
    Object? vehicleType = null,
    Object? plateNumber = null,
    Object? status = null,
    Object? proposedFareAmount = null,
    Object? driverRating = freezed,
  }) {
    return _then(
      BookingOffer(
        offerId: null == offerId
            ? _self.offerId
            : offerId // ignore: cast_nullable_to_non_nullable
                  as String,
        sessionId: null == sessionId
            ? _self.sessionId
            : sessionId // ignore: cast_nullable_to_non_nullable
                  as String,
        driverId: null == driverId
            ? _self.driverId
            : driverId // ignore: cast_nullable_to_non_nullable
                  as String,
        driverName: null == driverName
            ? _self.driverName
            : driverName // ignore: cast_nullable_to_non_nullable
                  as String,
        vehicleType: null == vehicleType
            ? _self.vehicleType
            : vehicleType // ignore: cast_nullable_to_non_nullable
                  as String,
        plateNumber: null == plateNumber
            ? _self.plateNumber
            : plateNumber // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        proposedFareAmount: null == proposedFareAmount
            ? _self.proposedFareAmount
            : proposedFareAmount // ignore: cast_nullable_to_non_nullable
                  as int,
        driverRating: freezed == driverRating
            ? _self.driverRating
            : driverRating // ignore: cast_nullable_to_non_nullable
                  as double?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable(createToJson: false)
class _BookingOffer extends BookingOffer {
  const _BookingOffer({
    @JsonKey(readValue: _readOfferId, fromJson: _trimmedText)
    required this.offerId,
    @JsonKey(name: 'session_id', fromJson: _trimmedText)
    required this.sessionId,
    @JsonKey(name: 'driver_id', fromJson: _trimmedText) required this.driverId,
    @JsonKey(name: 'driver_name', fromJson: _trimmedText)
    required this.driverName,
    @JsonKey(name: 'vehicle_type', fromJson: _trimmedText)
    required this.vehicleType,
    @JsonKey(name: 'plate_number', fromJson: _trimmedText)
    required this.plateNumber,
    @JsonKey(fromJson: _status) required this.status,
    @JsonKey(name: 'proposed_fare', fromJson: _roundedFare)
    required this.proposedFareAmount,
    @JsonKey(name: 'driver_rating', fromJson: SafeParse.toNullableDouble)
    this.driverRating,
  }) : super._();
  factory _BookingOffer.fromJson(Map<String, dynamic> json) =>
      _$BookingOfferFromJson(json);

  @override
  @JsonKey(readValue: _readOfferId, fromJson: _trimmedText)
  final String offerId;
  @override
  @JsonKey(name: 'session_id', fromJson: _trimmedText)
  final String sessionId;
  @override
  @JsonKey(name: 'driver_id', fromJson: _trimmedText)
  final String driverId;
  @override
  @JsonKey(name: 'driver_name', fromJson: _trimmedText)
  final String driverName;
  @override
  @JsonKey(name: 'vehicle_type', fromJson: _trimmedText)
  final String vehicleType;
  @override
  @JsonKey(name: 'plate_number', fromJson: _trimmedText)
  final String plateNumber;
  @override
  @JsonKey(fromJson: _status)
  final String status;
  @override
  @JsonKey(name: 'proposed_fare', fromJson: _roundedFare)
  final int proposedFareAmount;
  @override
  @JsonKey(name: 'driver_rating', fromJson: SafeParse.toNullableDouble)
  final double? driverRating;

  /// Create a copy of BookingOffer
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$BookingOfferCopyWith<_BookingOffer> get copyWith =>
      __$BookingOfferCopyWithImpl<_BookingOffer>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _BookingOffer &&
            (identical(other.offerId, offerId) || other.offerId == offerId) &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.driverId, driverId) ||
                other.driverId == driverId) &&
            (identical(other.driverName, driverName) ||
                other.driverName == driverName) &&
            (identical(other.vehicleType, vehicleType) ||
                other.vehicleType == vehicleType) &&
            (identical(other.plateNumber, plateNumber) ||
                other.plateNumber == plateNumber) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.proposedFareAmount, proposedFareAmount) ||
                other.proposedFareAmount == proposedFareAmount) &&
            (identical(other.driverRating, driverRating) ||
                other.driverRating == driverRating));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      offerId,
      sessionId,
      driverId,
      driverName,
      vehicleType,
      plateNumber,
      status,
      proposedFareAmount,
      driverRating,
    );
  }

  @override
  String toString() {
    return 'BookingOffer(offerId: $offerId, sessionId: $sessionId, driverId: $driverId, driverName: $driverName, vehicleType: $vehicleType, plateNumber: $plateNumber, status: $status, proposedFareAmount: $proposedFareAmount, driverRating: $driverRating)';
  }
}

/// @nodoc
abstract mixin class _$BookingOfferCopyWith<$Res>
    implements $BookingOfferCopyWith<$Res> {
  factory _$BookingOfferCopyWith(
    _BookingOffer value,
    $Res Function(_BookingOffer) _then,
  ) = __$BookingOfferCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(readValue: _readOfferId, fromJson: _trimmedText) String offerId,
    @JsonKey(name: 'session_id', fromJson: _trimmedText) String sessionId,
    @JsonKey(name: 'driver_id', fromJson: _trimmedText) String driverId,
    @JsonKey(name: 'driver_name', fromJson: _trimmedText) String driverName,
    @JsonKey(name: 'vehicle_type', fromJson: _trimmedText) String vehicleType,
    @JsonKey(name: 'plate_number', fromJson: _trimmedText) String plateNumber,
    @JsonKey(fromJson: _status) String status,
    @JsonKey(name: 'proposed_fare', fromJson: _roundedFare)
    int proposedFareAmount,
    @JsonKey(name: 'driver_rating', fromJson: SafeParse.toNullableDouble)
    double? driverRating,
  });
}

/// @nodoc
class __$BookingOfferCopyWithImpl<$Res>
    implements _$BookingOfferCopyWith<$Res> {
  __$BookingOfferCopyWithImpl(this._self, this._then);

  final _BookingOffer _self;
  final $Res Function(_BookingOffer) _then;

  /// Create a copy of BookingOffer
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? offerId = null,
    Object? sessionId = null,
    Object? driverId = null,
    Object? driverName = null,
    Object? vehicleType = null,
    Object? plateNumber = null,
    Object? status = null,
    Object? proposedFareAmount = null,
    Object? driverRating = freezed,
  }) {
    return _then(
      _BookingOffer(
        offerId: null == offerId
            ? _self.offerId
            : offerId // ignore: cast_nullable_to_non_nullable
                  as String,
        sessionId: null == sessionId
            ? _self.sessionId
            : sessionId // ignore: cast_nullable_to_non_nullable
                  as String,
        driverId: null == driverId
            ? _self.driverId
            : driverId // ignore: cast_nullable_to_non_nullable
                  as String,
        driverName: null == driverName
            ? _self.driverName
            : driverName // ignore: cast_nullable_to_non_nullable
                  as String,
        vehicleType: null == vehicleType
            ? _self.vehicleType
            : vehicleType // ignore: cast_nullable_to_non_nullable
                  as String,
        plateNumber: null == plateNumber
            ? _self.plateNumber
            : plateNumber // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        proposedFareAmount: null == proposedFareAmount
            ? _self.proposedFareAmount
            : proposedFareAmount // ignore: cast_nullable_to_non_nullable
                  as int,
        driverRating: freezed == driverRating
            ? _self.driverRating
            : driverRating // ignore: cast_nullable_to_non_nullable
                  as double?,
      ),
    );
  }
}
