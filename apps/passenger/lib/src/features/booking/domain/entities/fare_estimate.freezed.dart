// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'fare_estimate.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$FareEstimate {
  @JsonKey(name: 'base_fare', fromJson: _baseFare)
  double get baseFare;
  @JsonKey(name: 'distance_charge', fromJson: _distanceCharge)
  double get distanceCharge;
  @JsonKey(name: 'time_charge', fromJson: _timeCharge)
  double get timeCharge;
  @JsonKey(name: 'surge_charge', fromJson: _surgeCharge)
  double get surgeCharge;
  @JsonKey(name: 'total_fare', fromJson: _totalFare)
  double get totalFare;
  @JsonKey(name: 'airport_surcharge', fromJson: _optionalNumber)
  double get airportSurcharge;
  @JsonKey(name: 'fare_discount', fromJson: _optionalNumber)
  double get fareDiscount;
  @JsonKey(name: 'passenger_count', fromJson: passengerCountOrOne)
  int get passengerCount;

  /// Create a copy of FareEstimate
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $FareEstimateCopyWith<FareEstimate> get copyWith =>
      _$FareEstimateCopyWithImpl<FareEstimate>(
        this as FareEstimate,
        _$identity,
      );

  /// Serializes this FareEstimate to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as FareEstimate;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is FareEstimate &&
            (identical(other.baseFare, _this.baseFare) ||
                other.baseFare == _this.baseFare) &&
            (identical(other.distanceCharge, _this.distanceCharge) ||
                other.distanceCharge == _this.distanceCharge) &&
            (identical(other.timeCharge, _this.timeCharge) ||
                other.timeCharge == _this.timeCharge) &&
            (identical(other.surgeCharge, _this.surgeCharge) ||
                other.surgeCharge == _this.surgeCharge) &&
            (identical(other.totalFare, _this.totalFare) ||
                other.totalFare == _this.totalFare) &&
            (identical(other.airportSurcharge, _this.airportSurcharge) ||
                other.airportSurcharge == _this.airportSurcharge) &&
            (identical(other.fareDiscount, _this.fareDiscount) ||
                other.fareDiscount == _this.fareDiscount) &&
            (identical(other.passengerCount, _this.passengerCount) ||
                other.passengerCount == _this.passengerCount));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as FareEstimate;
    return Object.hash(
      runtimeType,
      _this.baseFare,
      _this.distanceCharge,
      _this.timeCharge,
      _this.surgeCharge,
      _this.totalFare,
      _this.airportSurcharge,
      _this.fareDiscount,
      _this.passengerCount,
    );
  }

  @override
  String toString() {
    final _this = this as FareEstimate;
    return 'FareEstimate(baseFare: ${_this.baseFare}, distanceCharge: ${_this.distanceCharge}, timeCharge: ${_this.timeCharge}, surgeCharge: ${_this.surgeCharge}, totalFare: ${_this.totalFare}, airportSurcharge: ${_this.airportSurcharge}, fareDiscount: ${_this.fareDiscount}, passengerCount: ${_this.passengerCount})';
  }
}

/// @nodoc
abstract mixin class $FareEstimateCopyWith<$Res> {
  factory $FareEstimateCopyWith(
    FareEstimate value,
    $Res Function(FareEstimate) _then,
  ) = _$FareEstimateCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(name: 'base_fare', fromJson: _baseFare) double baseFare,
    @JsonKey(name: 'distance_charge', fromJson: _distanceCharge)
    double distanceCharge,
    @JsonKey(name: 'time_charge', fromJson: _timeCharge) double timeCharge,
    @JsonKey(name: 'surge_charge', fromJson: _surgeCharge) double surgeCharge,
    @JsonKey(name: 'total_fare', fromJson: _totalFare) double totalFare,
    @JsonKey(name: 'airport_surcharge', fromJson: _optionalNumber)
    double airportSurcharge,
    @JsonKey(name: 'fare_discount', fromJson: _optionalNumber)
    double fareDiscount,
    @JsonKey(name: 'passenger_count', fromJson: passengerCountOrOne)
    int passengerCount,
  });
}

/// @nodoc
class _$FareEstimateCopyWithImpl<$Res> implements $FareEstimateCopyWith<$Res> {
  _$FareEstimateCopyWithImpl(this._self, this._then);

  final FareEstimate _self;
  final $Res Function(FareEstimate) _then;

  /// Create a copy of FareEstimate
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? baseFare = null,
    Object? distanceCharge = null,
    Object? timeCharge = null,
    Object? surgeCharge = null,
    Object? totalFare = null,
    Object? airportSurcharge = null,
    Object? fareDiscount = null,
    Object? passengerCount = null,
  }) {
    return _then(
      FareEstimate(
        baseFare: null == baseFare
            ? _self.baseFare
            : baseFare // ignore: cast_nullable_to_non_nullable
                  as double,
        distanceCharge: null == distanceCharge
            ? _self.distanceCharge
            : distanceCharge // ignore: cast_nullable_to_non_nullable
                  as double,
        timeCharge: null == timeCharge
            ? _self.timeCharge
            : timeCharge // ignore: cast_nullable_to_non_nullable
                  as double,
        surgeCharge: null == surgeCharge
            ? _self.surgeCharge
            : surgeCharge // ignore: cast_nullable_to_non_nullable
                  as double,
        totalFare: null == totalFare
            ? _self.totalFare
            : totalFare // ignore: cast_nullable_to_non_nullable
                  as double,
        airportSurcharge: null == airportSurcharge
            ? _self.airportSurcharge
            : airportSurcharge // ignore: cast_nullable_to_non_nullable
                  as double,
        fareDiscount: null == fareDiscount
            ? _self.fareDiscount
            : fareDiscount // ignore: cast_nullable_to_non_nullable
                  as double,
        passengerCount: null == passengerCount
            ? _self.passengerCount
            : passengerCount // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(createToJson: true)
class _FareEstimate implements FareEstimate {
  const _FareEstimate({
    @JsonKey(name: 'base_fare', fromJson: _baseFare) required this.baseFare,
    @JsonKey(name: 'distance_charge', fromJson: _distanceCharge)
    required this.distanceCharge,
    @JsonKey(name: 'time_charge', fromJson: _timeCharge)
    required this.timeCharge,
    @JsonKey(name: 'surge_charge', fromJson: _surgeCharge)
    required this.surgeCharge,
    @JsonKey(name: 'total_fare', fromJson: _totalFare) required this.totalFare,
    @JsonKey(name: 'airport_surcharge', fromJson: _optionalNumber)
    this.airportSurcharge = 0,
    @JsonKey(name: 'fare_discount', fromJson: _optionalNumber)
    this.fareDiscount = 0,
    @JsonKey(name: 'passenger_count', fromJson: passengerCountOrOne)
    this.passengerCount = 1,
  });
  factory _FareEstimate.fromJson(Map<String, dynamic> json) =>
      _$FareEstimateFromJson(json);

  @override
  @JsonKey(name: 'base_fare', fromJson: _baseFare)
  final double baseFare;
  @override
  @JsonKey(name: 'distance_charge', fromJson: _distanceCharge)
  final double distanceCharge;
  @override
  @JsonKey(name: 'time_charge', fromJson: _timeCharge)
  final double timeCharge;
  @override
  @JsonKey(name: 'surge_charge', fromJson: _surgeCharge)
  final double surgeCharge;
  @override
  @JsonKey(name: 'total_fare', fromJson: _totalFare)
  final double totalFare;
  @override
  @JsonKey(name: 'airport_surcharge', fromJson: _optionalNumber)
  final double airportSurcharge;
  @override
  @JsonKey(name: 'fare_discount', fromJson: _optionalNumber)
  final double fareDiscount;
  @override
  @JsonKey(name: 'passenger_count', fromJson: passengerCountOrOne)
  final int passengerCount;

  /// Create a copy of FareEstimate
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$FareEstimateCopyWith<_FareEstimate> get copyWith =>
      __$FareEstimateCopyWithImpl<_FareEstimate>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$FareEstimateToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _FareEstimate &&
            (identical(other.baseFare, baseFare) ||
                other.baseFare == baseFare) &&
            (identical(other.distanceCharge, distanceCharge) ||
                other.distanceCharge == distanceCharge) &&
            (identical(other.timeCharge, timeCharge) ||
                other.timeCharge == timeCharge) &&
            (identical(other.surgeCharge, surgeCharge) ||
                other.surgeCharge == surgeCharge) &&
            (identical(other.totalFare, totalFare) ||
                other.totalFare == totalFare) &&
            (identical(other.airportSurcharge, airportSurcharge) ||
                other.airportSurcharge == airportSurcharge) &&
            (identical(other.fareDiscount, fareDiscount) ||
                other.fareDiscount == fareDiscount) &&
            (identical(other.passengerCount, passengerCount) ||
                other.passengerCount == passengerCount));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      baseFare,
      distanceCharge,
      timeCharge,
      surgeCharge,
      totalFare,
      airportSurcharge,
      fareDiscount,
      passengerCount,
    );
  }

  @override
  String toString() {
    return 'FareEstimate(baseFare: $baseFare, distanceCharge: $distanceCharge, timeCharge: $timeCharge, surgeCharge: $surgeCharge, totalFare: $totalFare, airportSurcharge: $airportSurcharge, fareDiscount: $fareDiscount, passengerCount: $passengerCount)';
  }
}

/// @nodoc
abstract mixin class _$FareEstimateCopyWith<$Res>
    implements $FareEstimateCopyWith<$Res> {
  factory _$FareEstimateCopyWith(
    _FareEstimate value,
    $Res Function(_FareEstimate) _then,
  ) = __$FareEstimateCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(name: 'base_fare', fromJson: _baseFare) double baseFare,
    @JsonKey(name: 'distance_charge', fromJson: _distanceCharge)
    double distanceCharge,
    @JsonKey(name: 'time_charge', fromJson: _timeCharge) double timeCharge,
    @JsonKey(name: 'surge_charge', fromJson: _surgeCharge) double surgeCharge,
    @JsonKey(name: 'total_fare', fromJson: _totalFare) double totalFare,
    @JsonKey(name: 'airport_surcharge', fromJson: _optionalNumber)
    double airportSurcharge,
    @JsonKey(name: 'fare_discount', fromJson: _optionalNumber)
    double fareDiscount,
    @JsonKey(name: 'passenger_count', fromJson: passengerCountOrOne)
    int passengerCount,
  });
}

/// @nodoc
class __$FareEstimateCopyWithImpl<$Res>
    implements _$FareEstimateCopyWith<$Res> {
  __$FareEstimateCopyWithImpl(this._self, this._then);

  final _FareEstimate _self;
  final $Res Function(_FareEstimate) _then;

  /// Create a copy of FareEstimate
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? baseFare = null,
    Object? distanceCharge = null,
    Object? timeCharge = null,
    Object? surgeCharge = null,
    Object? totalFare = null,
    Object? airportSurcharge = null,
    Object? fareDiscount = null,
    Object? passengerCount = null,
  }) {
    return _then(
      _FareEstimate(
        baseFare: null == baseFare
            ? _self.baseFare
            : baseFare // ignore: cast_nullable_to_non_nullable
                  as double,
        distanceCharge: null == distanceCharge
            ? _self.distanceCharge
            : distanceCharge // ignore: cast_nullable_to_non_nullable
                  as double,
        timeCharge: null == timeCharge
            ? _self.timeCharge
            : timeCharge // ignore: cast_nullable_to_non_nullable
                  as double,
        surgeCharge: null == surgeCharge
            ? _self.surgeCharge
            : surgeCharge // ignore: cast_nullable_to_non_nullable
                  as double,
        totalFare: null == totalFare
            ? _self.totalFare
            : totalFare // ignore: cast_nullable_to_non_nullable
                  as double,
        airportSurcharge: null == airportSurcharge
            ? _self.airportSurcharge
            : airportSurcharge // ignore: cast_nullable_to_non_nullable
                  as double,
        fareDiscount: null == fareDiscount
            ? _self.fareDiscount
            : fareDiscount // ignore: cast_nullable_to_non_nullable
                  as double,
        passengerCount: null == passengerCount
            ? _self.passengerCount
            : passengerCount // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}
