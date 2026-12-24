// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'booking_session_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BookingSessionRequest {
  @JsonKey(name: 'pickup_latitude', fromJson: SafeParse.toDouble)
  double get pickupLatitude;
  @JsonKey(name: 'pickup_longitude', fromJson: SafeParse.toDouble)
  double get pickupLongitude;
  @JsonKey(name: 'pickup_name', fromJson: _trimmedText)
  String get pickupName;
  @JsonKey(name: 'dropoff_latitude', fromJson: SafeParse.toDouble)
  double get dropoffLatitude;
  @JsonKey(name: 'dropoff_longitude', fromJson: SafeParse.toDouble)
  double get dropoffLongitude;
  @JsonKey(name: 'dropoff_name', fromJson: _trimmedText)
  String get dropoffName;
  @JsonKey(name: 'distance_km', fromJson: SafeParse.toDouble)
  double get distanceKm;
  @JsonKey(name: 'duration_minutes', fromJson: SafeParse.toDouble)
  double get durationMinutes;
  @JsonKey(name: 'custom_fare', fromJson: _fareAmount)
  int get customFareAmount;
  @JsonKey(name: 'passenger_note', fromJson: _text)
  String get passengerNote;
  @JsonKey(
    name: 'fare_discount',
    fromJson: FareDiscount.fromWire,
    toJson: _appliedDiscount,
    includeIfNull: false,
  )
  FareDiscount get fareDiscount;
  @JsonKey(
    name: 'passenger_count',
    fromJson: passengerCountOrOne,
    toJson: _groupSize,
    includeIfNull: false,
  )
  int get passengerCount;
  @JsonKey(
    name: 'payment_method',
    fromJson: PaymentMethod.fromWire,
    toJson: _paymentMethod,
  )
  PaymentMethod get paymentMethod;
  @JsonKey(
    name: 'target_driver_id',
    fromJson: _optionalRoundedInt,
    includeIfNull: false,
  )
  int? get targetDriverId;
  @JsonKey(includeFromJson: false, includeToJson: false)
  String? get idempotencyKey;

  /// Create a copy of BookingSessionRequest
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $BookingSessionRequestCopyWith<BookingSessionRequest> get copyWith =>
      _$BookingSessionRequestCopyWithImpl<BookingSessionRequest>(
        this as BookingSessionRequest,
        _$identity,
      );

  /// Serializes this BookingSessionRequest to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as BookingSessionRequest;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is BookingSessionRequest &&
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
            (identical(other.customFareAmount, _this.customFareAmount) ||
                other.customFareAmount == _this.customFareAmount) &&
            (identical(other.passengerNote, _this.passengerNote) ||
                other.passengerNote == _this.passengerNote) &&
            (identical(other.fareDiscount, _this.fareDiscount) ||
                other.fareDiscount == _this.fareDiscount) &&
            (identical(other.passengerCount, _this.passengerCount) ||
                other.passengerCount == _this.passengerCount) &&
            (identical(other.paymentMethod, _this.paymentMethod) ||
                other.paymentMethod == _this.paymentMethod) &&
            (identical(other.targetDriverId, _this.targetDriverId) ||
                other.targetDriverId == _this.targetDriverId) &&
            (identical(other.idempotencyKey, _this.idempotencyKey) ||
                other.idempotencyKey == _this.idempotencyKey));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as BookingSessionRequest;
    return Object.hash(
      runtimeType,
      _this.pickupLatitude,
      _this.pickupLongitude,
      _this.pickupName,
      _this.dropoffLatitude,
      _this.dropoffLongitude,
      _this.dropoffName,
      _this.distanceKm,
      _this.durationMinutes,
      _this.customFareAmount,
      _this.passengerNote,
      _this.fareDiscount,
      _this.passengerCount,
      _this.paymentMethod,
      _this.targetDriverId,
      _this.idempotencyKey,
    );
  }

  @override
  String toString() {
    final _this = this as BookingSessionRequest;
    return 'BookingSessionRequest(pickupLatitude: ${_this.pickupLatitude}, pickupLongitude: ${_this.pickupLongitude}, pickupName: ${_this.pickupName}, dropoffLatitude: ${_this.dropoffLatitude}, dropoffLongitude: ${_this.dropoffLongitude}, dropoffName: ${_this.dropoffName}, distanceKm: ${_this.distanceKm}, durationMinutes: ${_this.durationMinutes}, customFareAmount: ${_this.customFareAmount}, passengerNote: ${_this.passengerNote}, fareDiscount: ${_this.fareDiscount}, passengerCount: ${_this.passengerCount}, paymentMethod: ${_this.paymentMethod}, targetDriverId: ${_this.targetDriverId}, idempotencyKey: ${_this.idempotencyKey})';
  }
}

/// @nodoc
abstract mixin class $BookingSessionRequestCopyWith<$Res> {
  factory $BookingSessionRequestCopyWith(
    BookingSessionRequest value,
    $Res Function(BookingSessionRequest) _then,
  ) = _$BookingSessionRequestCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(name: 'pickup_latitude', fromJson: SafeParse.toDouble)
    double pickupLatitude,
    @JsonKey(name: 'pickup_longitude', fromJson: SafeParse.toDouble)
    double pickupLongitude,
    @JsonKey(name: 'pickup_name', fromJson: _trimmedText) String pickupName,
    @JsonKey(name: 'dropoff_latitude', fromJson: SafeParse.toDouble)
    double dropoffLatitude,
    @JsonKey(name: 'dropoff_longitude', fromJson: SafeParse.toDouble)
    double dropoffLongitude,
    @JsonKey(name: 'dropoff_name', fromJson: _trimmedText) String dropoffName,
    @JsonKey(name: 'distance_km', fromJson: SafeParse.toDouble)
    double distanceKm,
    @JsonKey(name: 'duration_minutes', fromJson: SafeParse.toDouble)
    double durationMinutes,
    @JsonKey(name: 'custom_fare', fromJson: _fareAmount) int customFareAmount,
    @JsonKey(name: 'passenger_note', fromJson: _text) String passengerNote,
    @JsonKey(
      name: 'fare_discount',
      fromJson: FareDiscount.fromWire,
      toJson: _appliedDiscount,
      includeIfNull: false,
    )
    FareDiscount fareDiscount,
    @JsonKey(
      name: 'passenger_count',
      fromJson: passengerCountOrOne,
      toJson: _groupSize,
      includeIfNull: false,
    )
    int passengerCount,
    @JsonKey(
      name: 'payment_method',
      fromJson: PaymentMethod.fromWire,
      toJson: _paymentMethod,
    )
    PaymentMethod paymentMethod,
    @JsonKey(
      name: 'target_driver_id',
      fromJson: _optionalRoundedInt,
      includeIfNull: false,
    )
    int? targetDriverId,
    @JsonKey(includeFromJson: false, includeToJson: false)
    String? idempotencyKey,
  });
}

/// @nodoc
class _$BookingSessionRequestCopyWithImpl<$Res>
    implements $BookingSessionRequestCopyWith<$Res> {
  _$BookingSessionRequestCopyWithImpl(this._self, this._then);

  final BookingSessionRequest _self;
  final $Res Function(BookingSessionRequest) _then;

  /// Create a copy of BookingSessionRequest
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? pickupLatitude = null,
    Object? pickupLongitude = null,
    Object? pickupName = null,
    Object? dropoffLatitude = null,
    Object? dropoffLongitude = null,
    Object? dropoffName = null,
    Object? distanceKm = null,
    Object? durationMinutes = null,
    Object? customFareAmount = null,
    Object? passengerNote = null,
    Object? fareDiscount = null,
    Object? passengerCount = null,
    Object? paymentMethod = null,
    Object? targetDriverId = freezed,
    Object? idempotencyKey = freezed,
  }) {
    return _then(
      BookingSessionRequest(
        pickupLatitude: null == pickupLatitude
            ? _self.pickupLatitude
            : pickupLatitude // ignore: cast_nullable_to_non_nullable
                  as double,
        pickupLongitude: null == pickupLongitude
            ? _self.pickupLongitude
            : pickupLongitude // ignore: cast_nullable_to_non_nullable
                  as double,
        pickupName: null == pickupName
            ? _self.pickupName
            : pickupName // ignore: cast_nullable_to_non_nullable
                  as String,
        dropoffLatitude: null == dropoffLatitude
            ? _self.dropoffLatitude
            : dropoffLatitude // ignore: cast_nullable_to_non_nullable
                  as double,
        dropoffLongitude: null == dropoffLongitude
            ? _self.dropoffLongitude
            : dropoffLongitude // ignore: cast_nullable_to_non_nullable
                  as double,
        dropoffName: null == dropoffName
            ? _self.dropoffName
            : dropoffName // ignore: cast_nullable_to_non_nullable
                  as String,
        distanceKm: null == distanceKm
            ? _self.distanceKm
            : distanceKm // ignore: cast_nullable_to_non_nullable
                  as double,
        durationMinutes: null == durationMinutes
            ? _self.durationMinutes
            : durationMinutes // ignore: cast_nullable_to_non_nullable
                  as double,
        customFareAmount: null == customFareAmount
            ? _self.customFareAmount
            : customFareAmount // ignore: cast_nullable_to_non_nullable
                  as int,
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
        paymentMethod: null == paymentMethod
            ? _self.paymentMethod
            : paymentMethod // ignore: cast_nullable_to_non_nullable
                  as PaymentMethod,
        targetDriverId: freezed == targetDriverId
            ? _self.targetDriverId
            : targetDriverId // ignore: cast_nullable_to_non_nullable
                  as int?,
        idempotencyKey: freezed == idempotencyKey
            ? _self.idempotencyKey
            : idempotencyKey // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(createToJson: true)
class _BookingSessionRequest extends BookingSessionRequest {
  const _BookingSessionRequest({
    @JsonKey(name: 'pickup_latitude', fromJson: SafeParse.toDouble)
    required this.pickupLatitude,
    @JsonKey(name: 'pickup_longitude', fromJson: SafeParse.toDouble)
    required this.pickupLongitude,
    @JsonKey(name: 'pickup_name', fromJson: _trimmedText)
    required this.pickupName,
    @JsonKey(name: 'dropoff_latitude', fromJson: SafeParse.toDouble)
    required this.dropoffLatitude,
    @JsonKey(name: 'dropoff_longitude', fromJson: SafeParse.toDouble)
    required this.dropoffLongitude,
    @JsonKey(name: 'dropoff_name', fromJson: _trimmedText)
    required this.dropoffName,
    @JsonKey(name: 'distance_km', fromJson: SafeParse.toDouble)
    required this.distanceKm,
    @JsonKey(name: 'duration_minutes', fromJson: SafeParse.toDouble)
    required this.durationMinutes,
    @JsonKey(name: 'custom_fare', fromJson: _fareAmount)
    required this.customFareAmount,
    @JsonKey(name: 'passenger_note', fromJson: _text)
    required this.passengerNote,
    @JsonKey(
      name: 'fare_discount',
      fromJson: FareDiscount.fromWire,
      toJson: _appliedDiscount,
      includeIfNull: false,
    )
    this.fareDiscount = FareDiscount.none,
    @JsonKey(
      name: 'passenger_count',
      fromJson: passengerCountOrOne,
      toJson: _groupSize,
      includeIfNull: false,
    )
    this.passengerCount = 1,
    @JsonKey(
      name: 'payment_method',
      fromJson: PaymentMethod.fromWire,
      toJson: _paymentMethod,
    )
    this.paymentMethod = PaymentMethod.cash,
    @JsonKey(
      name: 'target_driver_id',
      fromJson: _optionalRoundedInt,
      includeIfNull: false,
    )
    this.targetDriverId,
    @JsonKey(includeFromJson: false, includeToJson: false) this.idempotencyKey,
  }) : super._();
  factory _BookingSessionRequest.fromJson(Map<String, dynamic> json) =>
      _$BookingSessionRequestFromJson(json);

  @override
  @JsonKey(name: 'pickup_latitude', fromJson: SafeParse.toDouble)
  final double pickupLatitude;
  @override
  @JsonKey(name: 'pickup_longitude', fromJson: SafeParse.toDouble)
  final double pickupLongitude;
  @override
  @JsonKey(name: 'pickup_name', fromJson: _trimmedText)
  final String pickupName;
  @override
  @JsonKey(name: 'dropoff_latitude', fromJson: SafeParse.toDouble)
  final double dropoffLatitude;
  @override
  @JsonKey(name: 'dropoff_longitude', fromJson: SafeParse.toDouble)
  final double dropoffLongitude;
  @override
  @JsonKey(name: 'dropoff_name', fromJson: _trimmedText)
  final String dropoffName;
  @override
  @JsonKey(name: 'distance_km', fromJson: SafeParse.toDouble)
  final double distanceKm;
  @override
  @JsonKey(name: 'duration_minutes', fromJson: SafeParse.toDouble)
  final double durationMinutes;
  @override
  @JsonKey(name: 'custom_fare', fromJson: _fareAmount)
  final int customFareAmount;
  @override
  @JsonKey(name: 'passenger_note', fromJson: _text)
  final String passengerNote;
  @override
  @JsonKey(
    name: 'fare_discount',
    fromJson: FareDiscount.fromWire,
    toJson: _appliedDiscount,
    includeIfNull: false,
  )
  final FareDiscount fareDiscount;
  @override
  @JsonKey(
    name: 'passenger_count',
    fromJson: passengerCountOrOne,
    toJson: _groupSize,
    includeIfNull: false,
  )
  final int passengerCount;
  @override
  @JsonKey(
    name: 'payment_method',
    fromJson: PaymentMethod.fromWire,
    toJson: _paymentMethod,
  )
  final PaymentMethod paymentMethod;
  @override
  @JsonKey(
    name: 'target_driver_id',
    fromJson: _optionalRoundedInt,
    includeIfNull: false,
  )
  final int? targetDriverId;
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  final String? idempotencyKey;

  /// Create a copy of BookingSessionRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$BookingSessionRequestCopyWith<_BookingSessionRequest> get copyWith =>
      __$BookingSessionRequestCopyWithImpl<_BookingSessionRequest>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$BookingSessionRequestToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _BookingSessionRequest &&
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
            (identical(other.customFareAmount, customFareAmount) ||
                other.customFareAmount == customFareAmount) &&
            (identical(other.passengerNote, passengerNote) ||
                other.passengerNote == passengerNote) &&
            (identical(other.fareDiscount, fareDiscount) ||
                other.fareDiscount == fareDiscount) &&
            (identical(other.passengerCount, passengerCount) ||
                other.passengerCount == passengerCount) &&
            (identical(other.paymentMethod, paymentMethod) ||
                other.paymentMethod == paymentMethod) &&
            (identical(other.targetDriverId, targetDriverId) ||
                other.targetDriverId == targetDriverId) &&
            (identical(other.idempotencyKey, idempotencyKey) ||
                other.idempotencyKey == idempotencyKey));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      pickupLatitude,
      pickupLongitude,
      pickupName,
      dropoffLatitude,
      dropoffLongitude,
      dropoffName,
      distanceKm,
      durationMinutes,
      customFareAmount,
      passengerNote,
      fareDiscount,
      passengerCount,
      paymentMethod,
      targetDriverId,
      idempotencyKey,
    );
  }

  @override
  String toString() {
    return 'BookingSessionRequest(pickupLatitude: $pickupLatitude, pickupLongitude: $pickupLongitude, pickupName: $pickupName, dropoffLatitude: $dropoffLatitude, dropoffLongitude: $dropoffLongitude, dropoffName: $dropoffName, distanceKm: $distanceKm, durationMinutes: $durationMinutes, customFareAmount: $customFareAmount, passengerNote: $passengerNote, fareDiscount: $fareDiscount, passengerCount: $passengerCount, paymentMethod: $paymentMethod, targetDriverId: $targetDriverId, idempotencyKey: $idempotencyKey)';
  }
}

/// @nodoc
abstract mixin class _$BookingSessionRequestCopyWith<$Res>
    implements $BookingSessionRequestCopyWith<$Res> {
  factory _$BookingSessionRequestCopyWith(
    _BookingSessionRequest value,
    $Res Function(_BookingSessionRequest) _then,
  ) = __$BookingSessionRequestCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(name: 'pickup_latitude', fromJson: SafeParse.toDouble)
    double pickupLatitude,
    @JsonKey(name: 'pickup_longitude', fromJson: SafeParse.toDouble)
    double pickupLongitude,
    @JsonKey(name: 'pickup_name', fromJson: _trimmedText) String pickupName,
    @JsonKey(name: 'dropoff_latitude', fromJson: SafeParse.toDouble)
    double dropoffLatitude,
    @JsonKey(name: 'dropoff_longitude', fromJson: SafeParse.toDouble)
    double dropoffLongitude,
    @JsonKey(name: 'dropoff_name', fromJson: _trimmedText) String dropoffName,
    @JsonKey(name: 'distance_km', fromJson: SafeParse.toDouble)
    double distanceKm,
    @JsonKey(name: 'duration_minutes', fromJson: SafeParse.toDouble)
    double durationMinutes,
    @JsonKey(name: 'custom_fare', fromJson: _fareAmount) int customFareAmount,
    @JsonKey(name: 'passenger_note', fromJson: _text) String passengerNote,
    @JsonKey(
      name: 'fare_discount',
      fromJson: FareDiscount.fromWire,
      toJson: _appliedDiscount,
      includeIfNull: false,
    )
    FareDiscount fareDiscount,
    @JsonKey(
      name: 'passenger_count',
      fromJson: passengerCountOrOne,
      toJson: _groupSize,
      includeIfNull: false,
    )
    int passengerCount,
    @JsonKey(
      name: 'payment_method',
      fromJson: PaymentMethod.fromWire,
      toJson: _paymentMethod,
    )
    PaymentMethod paymentMethod,
    @JsonKey(
      name: 'target_driver_id',
      fromJson: _optionalRoundedInt,
      includeIfNull: false,
    )
    int? targetDriverId,
    @JsonKey(includeFromJson: false, includeToJson: false)
    String? idempotencyKey,
  });
}

/// @nodoc
class __$BookingSessionRequestCopyWithImpl<$Res>
    implements _$BookingSessionRequestCopyWith<$Res> {
  __$BookingSessionRequestCopyWithImpl(this._self, this._then);

  final _BookingSessionRequest _self;
  final $Res Function(_BookingSessionRequest) _then;

  /// Create a copy of BookingSessionRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? pickupLatitude = null,
    Object? pickupLongitude = null,
    Object? pickupName = null,
    Object? dropoffLatitude = null,
    Object? dropoffLongitude = null,
    Object? dropoffName = null,
    Object? distanceKm = null,
    Object? durationMinutes = null,
    Object? customFareAmount = null,
    Object? passengerNote = null,
    Object? fareDiscount = null,
    Object? passengerCount = null,
    Object? paymentMethod = null,
    Object? targetDriverId = freezed,
    Object? idempotencyKey = freezed,
  }) {
    return _then(
      _BookingSessionRequest(
        pickupLatitude: null == pickupLatitude
            ? _self.pickupLatitude
            : pickupLatitude // ignore: cast_nullable_to_non_nullable
                  as double,
        pickupLongitude: null == pickupLongitude
            ? _self.pickupLongitude
            : pickupLongitude // ignore: cast_nullable_to_non_nullable
                  as double,
        pickupName: null == pickupName
            ? _self.pickupName
            : pickupName // ignore: cast_nullable_to_non_nullable
                  as String,
        dropoffLatitude: null == dropoffLatitude
            ? _self.dropoffLatitude
            : dropoffLatitude // ignore: cast_nullable_to_non_nullable
                  as double,
        dropoffLongitude: null == dropoffLongitude
            ? _self.dropoffLongitude
            : dropoffLongitude // ignore: cast_nullable_to_non_nullable
                  as double,
        dropoffName: null == dropoffName
            ? _self.dropoffName
            : dropoffName // ignore: cast_nullable_to_non_nullable
                  as String,
        distanceKm: null == distanceKm
            ? _self.distanceKm
            : distanceKm // ignore: cast_nullable_to_non_nullable
                  as double,
        durationMinutes: null == durationMinutes
            ? _self.durationMinutes
            : durationMinutes // ignore: cast_nullable_to_non_nullable
                  as double,
        customFareAmount: null == customFareAmount
            ? _self.customFareAmount
            : customFareAmount // ignore: cast_nullable_to_non_nullable
                  as int,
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
        paymentMethod: null == paymentMethod
            ? _self.paymentMethod
            : paymentMethod // ignore: cast_nullable_to_non_nullable
                  as PaymentMethod,
        targetDriverId: freezed == targetDriverId
            ? _self.targetDriverId
            : targetDriverId // ignore: cast_nullable_to_non_nullable
                  as int?,
        idempotencyKey: freezed == idempotencyKey
            ? _self.idempotencyKey
            : idempotencyKey // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}
