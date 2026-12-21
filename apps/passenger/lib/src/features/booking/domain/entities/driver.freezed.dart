// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'driver.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Driver {
  @JsonKey(readValue: _readId, fromJson: _text)
  String get id;
  @JsonKey(readValue: _readName, fromJson: _text)
  String get name;
  @JsonKey(readValue: _readVehicleType, fromJson: _text)
  String get vehicleType;
  @JsonKey(readValue: _readPlateNumber, fromJson: _text)
  String get plateNumber;
  @JsonKey(fromJson: SafeParse.toDouble)
  double get rating;
  @JsonKey(fromJson: SafeParse.toDouble)
  double get lat;
  @JsonKey(fromJson: SafeParse.toDouble)
  double get lng;
  @JsonKey(readValue: _readDistanceKm, fromJson: SafeParse.toDouble)
  double get distanceKm;
  @JsonKey(readValue: _readEtaMinutes, fromJson: SafeParse.toDouble)
  double get etaMinutes;
  @JsonKey(fromJson: SafeParse.toDouble)
  double get score;
  @JsonKey(readValue: _readOnboardPassengerCount, fromJson: _nullableInt)
  int? get onboardPassengerCount;
  @JsonKey(readValue: _readAvatarUrl, fromJson: _nullableString)
  String? get avatarUrl;
  @JsonKey(readValue: _readRecentFeedback, fromJson: _nullableString)
  String? get recentFeedback;

  /// Create a copy of Driver
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DriverCopyWith<Driver> get copyWith =>
      _$DriverCopyWithImpl<Driver>(this as Driver, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as Driver;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is Driver &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.name, _this.name) || other.name == _this.name) &&
            (identical(other.vehicleType, _this.vehicleType) ||
                other.vehicleType == _this.vehicleType) &&
            (identical(other.plateNumber, _this.plateNumber) ||
                other.plateNumber == _this.plateNumber) &&
            (identical(other.rating, _this.rating) ||
                other.rating == _this.rating) &&
            (identical(other.lat, _this.lat) || other.lat == _this.lat) &&
            (identical(other.lng, _this.lng) || other.lng == _this.lng) &&
            (identical(other.distanceKm, _this.distanceKm) ||
                other.distanceKm == _this.distanceKm) &&
            (identical(other.etaMinutes, _this.etaMinutes) ||
                other.etaMinutes == _this.etaMinutes) &&
            (identical(other.score, _this.score) ||
                other.score == _this.score) &&
            (identical(
                  other.onboardPassengerCount,
                  _this.onboardPassengerCount,
                ) ||
                other.onboardPassengerCount == _this.onboardPassengerCount) &&
            (identical(other.avatarUrl, _this.avatarUrl) ||
                other.avatarUrl == _this.avatarUrl) &&
            (identical(other.recentFeedback, _this.recentFeedback) ||
                other.recentFeedback == _this.recentFeedback));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as Driver;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.name,
      _this.vehicleType,
      _this.plateNumber,
      _this.rating,
      _this.lat,
      _this.lng,
      _this.distanceKm,
      _this.etaMinutes,
      _this.score,
      _this.onboardPassengerCount,
      _this.avatarUrl,
      _this.recentFeedback,
    );
  }

  @override
  String toString() {
    final _this = this as Driver;
    return 'Driver(id: ${_this.id}, name: ${_this.name}, vehicleType: ${_this.vehicleType}, plateNumber: ${_this.plateNumber}, rating: ${_this.rating}, lat: ${_this.lat}, lng: ${_this.lng}, distanceKm: ${_this.distanceKm}, etaMinutes: ${_this.etaMinutes}, score: ${_this.score}, onboardPassengerCount: ${_this.onboardPassengerCount}, avatarUrl: ${_this.avatarUrl}, recentFeedback: ${_this.recentFeedback})';
  }
}

/// @nodoc
abstract mixin class $DriverCopyWith<$Res> {
  factory $DriverCopyWith(Driver value, $Res Function(Driver) _then) =
      _$DriverCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(readValue: _readId, fromJson: _text) String id,
    @JsonKey(readValue: _readName, fromJson: _text) String name,
    @JsonKey(readValue: _readVehicleType, fromJson: _text) String vehicleType,
    @JsonKey(readValue: _readPlateNumber, fromJson: _text) String plateNumber,
    @JsonKey(fromJson: SafeParse.toDouble) double rating,
    @JsonKey(fromJson: SafeParse.toDouble) double lat,
    @JsonKey(fromJson: SafeParse.toDouble) double lng,
    @JsonKey(readValue: _readDistanceKm, fromJson: SafeParse.toDouble)
    double distanceKm,
    @JsonKey(readValue: _readEtaMinutes, fromJson: SafeParse.toDouble)
    double etaMinutes,
    @JsonKey(fromJson: SafeParse.toDouble) double score,
    @JsonKey(readValue: _readOnboardPassengerCount, fromJson: _nullableInt)
    int? onboardPassengerCount,
    @JsonKey(readValue: _readAvatarUrl, fromJson: _nullableString)
    String? avatarUrl,
    @JsonKey(readValue: _readRecentFeedback, fromJson: _nullableString)
    String? recentFeedback,
  });
}

/// @nodoc
class _$DriverCopyWithImpl<$Res> implements $DriverCopyWith<$Res> {
  _$DriverCopyWithImpl(this._self, this._then);

  final Driver _self;
  final $Res Function(Driver) _then;

  /// Create a copy of Driver
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? vehicleType = null,
    Object? plateNumber = null,
    Object? rating = null,
    Object? lat = null,
    Object? lng = null,
    Object? distanceKm = null,
    Object? etaMinutes = null,
    Object? score = null,
    Object? onboardPassengerCount = freezed,
    Object? avatarUrl = freezed,
    Object? recentFeedback = freezed,
  }) {
    return _then(
      Driver(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        vehicleType: null == vehicleType
            ? _self.vehicleType
            : vehicleType // ignore: cast_nullable_to_non_nullable
                  as String,
        plateNumber: null == plateNumber
            ? _self.plateNumber
            : plateNumber // ignore: cast_nullable_to_non_nullable
                  as String,
        rating: null == rating
            ? _self.rating
            : rating // ignore: cast_nullable_to_non_nullable
                  as double,
        lat: null == lat
            ? _self.lat
            : lat // ignore: cast_nullable_to_non_nullable
                  as double,
        lng: null == lng
            ? _self.lng
            : lng // ignore: cast_nullable_to_non_nullable
                  as double,
        distanceKm: null == distanceKm
            ? _self.distanceKm
            : distanceKm // ignore: cast_nullable_to_non_nullable
                  as double,
        etaMinutes: null == etaMinutes
            ? _self.etaMinutes
            : etaMinutes // ignore: cast_nullable_to_non_nullable
                  as double,
        score: null == score
            ? _self.score
            : score // ignore: cast_nullable_to_non_nullable
                  as double,
        onboardPassengerCount: freezed == onboardPassengerCount
            ? _self.onboardPassengerCount
            : onboardPassengerCount // ignore: cast_nullable_to_non_nullable
                  as int?,
        avatarUrl: freezed == avatarUrl
            ? _self.avatarUrl
            : avatarUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        recentFeedback: freezed == recentFeedback
            ? _self.recentFeedback
            : recentFeedback // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable(createToJson: false)
class _Driver extends Driver {
  const _Driver({
    @JsonKey(readValue: _readId, fromJson: _text) required this.id,
    @JsonKey(readValue: _readName, fromJson: _text) required this.name,
    @JsonKey(readValue: _readVehicleType, fromJson: _text)
    required this.vehicleType,
    @JsonKey(readValue: _readPlateNumber, fromJson: _text)
    required this.plateNumber,
    @JsonKey(fromJson: SafeParse.toDouble) required this.rating,
    @JsonKey(fromJson: SafeParse.toDouble) required this.lat,
    @JsonKey(fromJson: SafeParse.toDouble) required this.lng,
    @JsonKey(readValue: _readDistanceKm, fromJson: SafeParse.toDouble)
    required this.distanceKm,
    @JsonKey(readValue: _readEtaMinutes, fromJson: SafeParse.toDouble)
    required this.etaMinutes,
    @JsonKey(fromJson: SafeParse.toDouble) required this.score,
    @JsonKey(readValue: _readOnboardPassengerCount, fromJson: _nullableInt)
    this.onboardPassengerCount,
    @JsonKey(readValue: _readAvatarUrl, fromJson: _nullableString)
    this.avatarUrl,
    @JsonKey(readValue: _readRecentFeedback, fromJson: _nullableString)
    this.recentFeedback,
  }) : super._();
  factory _Driver.fromJson(Map<String, dynamic> json) => _$DriverFromJson(json);

  @override
  @JsonKey(readValue: _readId, fromJson: _text)
  final String id;
  @override
  @JsonKey(readValue: _readName, fromJson: _text)
  final String name;
  @override
  @JsonKey(readValue: _readVehicleType, fromJson: _text)
  final String vehicleType;
  @override
  @JsonKey(readValue: _readPlateNumber, fromJson: _text)
  final String plateNumber;
  @override
  @JsonKey(fromJson: SafeParse.toDouble)
  final double rating;
  @override
  @JsonKey(fromJson: SafeParse.toDouble)
  final double lat;
  @override
  @JsonKey(fromJson: SafeParse.toDouble)
  final double lng;
  @override
  @JsonKey(readValue: _readDistanceKm, fromJson: SafeParse.toDouble)
  final double distanceKm;
  @override
  @JsonKey(readValue: _readEtaMinutes, fromJson: SafeParse.toDouble)
  final double etaMinutes;
  @override
  @JsonKey(fromJson: SafeParse.toDouble)
  final double score;
  @override
  @JsonKey(readValue: _readOnboardPassengerCount, fromJson: _nullableInt)
  final int? onboardPassengerCount;
  @override
  @JsonKey(readValue: _readAvatarUrl, fromJson: _nullableString)
  final String? avatarUrl;
  @override
  @JsonKey(readValue: _readRecentFeedback, fromJson: _nullableString)
  final String? recentFeedback;

  /// Create a copy of Driver
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$DriverCopyWith<_Driver> get copyWith =>
      __$DriverCopyWithImpl<_Driver>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _Driver &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.vehicleType, vehicleType) ||
                other.vehicleType == vehicleType) &&
            (identical(other.plateNumber, plateNumber) ||
                other.plateNumber == plateNumber) &&
            (identical(other.rating, rating) || other.rating == rating) &&
            (identical(other.lat, lat) || other.lat == lat) &&
            (identical(other.lng, lng) || other.lng == lng) &&
            (identical(other.distanceKm, distanceKm) ||
                other.distanceKm == distanceKm) &&
            (identical(other.etaMinutes, etaMinutes) ||
                other.etaMinutes == etaMinutes) &&
            (identical(other.score, score) || other.score == score) &&
            (identical(other.onboardPassengerCount, onboardPassengerCount) ||
                other.onboardPassengerCount == onboardPassengerCount) &&
            (identical(other.avatarUrl, avatarUrl) ||
                other.avatarUrl == avatarUrl) &&
            (identical(other.recentFeedback, recentFeedback) ||
                other.recentFeedback == recentFeedback));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      id,
      name,
      vehicleType,
      plateNumber,
      rating,
      lat,
      lng,
      distanceKm,
      etaMinutes,
      score,
      onboardPassengerCount,
      avatarUrl,
      recentFeedback,
    );
  }

  @override
  String toString() {
    return 'Driver(id: $id, name: $name, vehicleType: $vehicleType, plateNumber: $plateNumber, rating: $rating, lat: $lat, lng: $lng, distanceKm: $distanceKm, etaMinutes: $etaMinutes, score: $score, onboardPassengerCount: $onboardPassengerCount, avatarUrl: $avatarUrl, recentFeedback: $recentFeedback)';
  }
}

/// @nodoc
abstract mixin class _$DriverCopyWith<$Res> implements $DriverCopyWith<$Res> {
  factory _$DriverCopyWith(_Driver value, $Res Function(_Driver) _then) =
      __$DriverCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(readValue: _readId, fromJson: _text) String id,
    @JsonKey(readValue: _readName, fromJson: _text) String name,
    @JsonKey(readValue: _readVehicleType, fromJson: _text) String vehicleType,
    @JsonKey(readValue: _readPlateNumber, fromJson: _text) String plateNumber,
    @JsonKey(fromJson: SafeParse.toDouble) double rating,
    @JsonKey(fromJson: SafeParse.toDouble) double lat,
    @JsonKey(fromJson: SafeParse.toDouble) double lng,
    @JsonKey(readValue: _readDistanceKm, fromJson: SafeParse.toDouble)
    double distanceKm,
    @JsonKey(readValue: _readEtaMinutes, fromJson: SafeParse.toDouble)
    double etaMinutes,
    @JsonKey(fromJson: SafeParse.toDouble) double score,
    @JsonKey(readValue: _readOnboardPassengerCount, fromJson: _nullableInt)
    int? onboardPassengerCount,
    @JsonKey(readValue: _readAvatarUrl, fromJson: _nullableString)
    String? avatarUrl,
    @JsonKey(readValue: _readRecentFeedback, fromJson: _nullableString)
    String? recentFeedback,
  });
}

/// @nodoc
class __$DriverCopyWithImpl<$Res> implements _$DriverCopyWith<$Res> {
  __$DriverCopyWithImpl(this._self, this._then);

  final _Driver _self;
  final $Res Function(_Driver) _then;

  /// Create a copy of Driver
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? vehicleType = null,
    Object? plateNumber = null,
    Object? rating = null,
    Object? lat = null,
    Object? lng = null,
    Object? distanceKm = null,
    Object? etaMinutes = null,
    Object? score = null,
    Object? onboardPassengerCount = freezed,
    Object? avatarUrl = freezed,
    Object? recentFeedback = freezed,
  }) {
    return _then(
      _Driver(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        vehicleType: null == vehicleType
            ? _self.vehicleType
            : vehicleType // ignore: cast_nullable_to_non_nullable
                  as String,
        plateNumber: null == plateNumber
            ? _self.plateNumber
            : plateNumber // ignore: cast_nullable_to_non_nullable
                  as String,
        rating: null == rating
            ? _self.rating
            : rating // ignore: cast_nullable_to_non_nullable
                  as double,
        lat: null == lat
            ? _self.lat
            : lat // ignore: cast_nullable_to_non_nullable
                  as double,
        lng: null == lng
            ? _self.lng
            : lng // ignore: cast_nullable_to_non_nullable
                  as double,
        distanceKm: null == distanceKm
            ? _self.distanceKm
            : distanceKm // ignore: cast_nullable_to_non_nullable
                  as double,
        etaMinutes: null == etaMinutes
            ? _self.etaMinutes
            : etaMinutes // ignore: cast_nullable_to_non_nullable
                  as double,
        score: null == score
            ? _self.score
            : score // ignore: cast_nullable_to_non_nullable
                  as double,
        onboardPassengerCount: freezed == onboardPassengerCount
            ? _self.onboardPassengerCount
            : onboardPassengerCount // ignore: cast_nullable_to_non_nullable
                  as int?,
        avatarUrl: freezed == avatarUrl
            ? _self.avatarUrl
            : avatarUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        recentFeedback: freezed == recentFeedback
            ? _self.recentFeedback
            : recentFeedback // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}
