// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'auth_credentials.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AuthCredentials {
  @JsonKey(readValue: _readDriverId, fromJson: _string)
  String get driverId;
  @JsonKey(readValue: _readDriverName, fromJson: _string)
  String get driverName;
  @JsonKey(readValue: _readDriverEmail, fromJson: _string)
  String get driverEmail;
  @JsonKey(fromJson: _vehicleType)
  String get vehicleType;
  @JsonKey(fromJson: _plateNumber)
  String get plateNumber;
  @JsonKey(fromJson: SafeParse.toDouble)
  double get rating;

  /// Create a copy of AuthCredentials
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $AuthCredentialsCopyWith<AuthCredentials> get copyWith =>
      _$AuthCredentialsCopyWithImpl<AuthCredentials>(
        this as AuthCredentials,
        _$identity,
      );

  /// Serializes this AuthCredentials to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as AuthCredentials;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is AuthCredentials &&
            (identical(other.driverId, _this.driverId) ||
                other.driverId == _this.driverId) &&
            (identical(other.driverName, _this.driverName) ||
                other.driverName == _this.driverName) &&
            (identical(other.driverEmail, _this.driverEmail) ||
                other.driverEmail == _this.driverEmail) &&
            (identical(other.vehicleType, _this.vehicleType) ||
                other.vehicleType == _this.vehicleType) &&
            (identical(other.plateNumber, _this.plateNumber) ||
                other.plateNumber == _this.plateNumber) &&
            (identical(other.rating, _this.rating) ||
                other.rating == _this.rating));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as AuthCredentials;
    return Object.hash(
      runtimeType,
      _this.driverId,
      _this.driverName,
      _this.driverEmail,
      _this.vehicleType,
      _this.plateNumber,
      _this.rating,
    );
  }
}

/// @nodoc
abstract mixin class $AuthCredentialsCopyWith<$Res> {
  factory $AuthCredentialsCopyWith(
    AuthCredentials value,
    $Res Function(AuthCredentials) _then,
  ) = _$AuthCredentialsCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(readValue: _readDriverId, fromJson: _string) String driverId,
    @JsonKey(readValue: _readDriverName, fromJson: _string) String driverName,
    @JsonKey(readValue: _readDriverEmail, fromJson: _string) String driverEmail,
    @JsonKey(fromJson: _vehicleType) String vehicleType,
    @JsonKey(fromJson: _plateNumber) String plateNumber,
    @JsonKey(fromJson: SafeParse.toDouble) double rating,
  });
}

/// @nodoc
class _$AuthCredentialsCopyWithImpl<$Res>
    implements $AuthCredentialsCopyWith<$Res> {
  _$AuthCredentialsCopyWithImpl(this._self, this._then);

  final AuthCredentials _self;
  final $Res Function(AuthCredentials) _then;

  /// Create a copy of AuthCredentials
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? driverId = null,
    Object? driverName = null,
    Object? driverEmail = null,
    Object? vehicleType = null,
    Object? plateNumber = null,
    Object? rating = null,
  }) {
    return _then(
      AuthCredentials(
        driverId: null == driverId
            ? _self.driverId
            : driverId // ignore: cast_nullable_to_non_nullable
                  as String,
        driverName: null == driverName
            ? _self.driverName
            : driverName // ignore: cast_nullable_to_non_nullable
                  as String,
        driverEmail: null == driverEmail
            ? _self.driverEmail
            : driverEmail // ignore: cast_nullable_to_non_nullable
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
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(createToJson: true)
class _AuthCredentials extends AuthCredentials {
  const _AuthCredentials({
    @JsonKey(readValue: _readDriverId, fromJson: _string)
    required this.driverId,
    @JsonKey(readValue: _readDriverName, fromJson: _string)
    required this.driverName,
    @JsonKey(readValue: _readDriverEmail, fromJson: _string)
    required this.driverEmail,
    @JsonKey(fromJson: _vehicleType) required this.vehicleType,
    @JsonKey(fromJson: _plateNumber) required this.plateNumber,
    @JsonKey(fromJson: SafeParse.toDouble) required this.rating,
  }) : super._();
  factory _AuthCredentials.fromJson(Map<String, dynamic> json) =>
      _$AuthCredentialsFromJson(json);

  @override
  @JsonKey(readValue: _readDriverId, fromJson: _string)
  final String driverId;
  @override
  @JsonKey(readValue: _readDriverName, fromJson: _string)
  final String driverName;
  @override
  @JsonKey(readValue: _readDriverEmail, fromJson: _string)
  final String driverEmail;
  @override
  @JsonKey(fromJson: _vehicleType)
  final String vehicleType;
  @override
  @JsonKey(fromJson: _plateNumber)
  final String plateNumber;
  @override
  @JsonKey(fromJson: SafeParse.toDouble)
  final double rating;

  /// Create a copy of AuthCredentials
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$AuthCredentialsCopyWith<_AuthCredentials> get copyWith =>
      __$AuthCredentialsCopyWithImpl<_AuthCredentials>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$AuthCredentialsToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _AuthCredentials &&
            (identical(other.driverId, driverId) ||
                other.driverId == driverId) &&
            (identical(other.driverName, driverName) ||
                other.driverName == driverName) &&
            (identical(other.driverEmail, driverEmail) ||
                other.driverEmail == driverEmail) &&
            (identical(other.vehicleType, vehicleType) ||
                other.vehicleType == vehicleType) &&
            (identical(other.plateNumber, plateNumber) ||
                other.plateNumber == plateNumber) &&
            (identical(other.rating, rating) || other.rating == rating));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      driverId,
      driverName,
      driverEmail,
      vehicleType,
      plateNumber,
      rating,
    );
  }
}

/// @nodoc
abstract mixin class _$AuthCredentialsCopyWith<$Res>
    implements $AuthCredentialsCopyWith<$Res> {
  factory _$AuthCredentialsCopyWith(
    _AuthCredentials value,
    $Res Function(_AuthCredentials) _then,
  ) = __$AuthCredentialsCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(readValue: _readDriverId, fromJson: _string) String driverId,
    @JsonKey(readValue: _readDriverName, fromJson: _string) String driverName,
    @JsonKey(readValue: _readDriverEmail, fromJson: _string) String driverEmail,
    @JsonKey(fromJson: _vehicleType) String vehicleType,
    @JsonKey(fromJson: _plateNumber) String plateNumber,
    @JsonKey(fromJson: SafeParse.toDouble) double rating,
  });
}

/// @nodoc
class __$AuthCredentialsCopyWithImpl<$Res>
    implements _$AuthCredentialsCopyWith<$Res> {
  __$AuthCredentialsCopyWithImpl(this._self, this._then);

  final _AuthCredentials _self;
  final $Res Function(_AuthCredentials) _then;

  /// Create a copy of AuthCredentials
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? driverId = null,
    Object? driverName = null,
    Object? driverEmail = null,
    Object? vehicleType = null,
    Object? plateNumber = null,
    Object? rating = null,
  }) {
    return _then(
      _AuthCredentials(
        driverId: null == driverId
            ? _self.driverId
            : driverId // ignore: cast_nullable_to_non_nullable
                  as String,
        driverName: null == driverName
            ? _self.driverName
            : driverName // ignore: cast_nullable_to_non_nullable
                  as String,
        driverEmail: null == driverEmail
            ? _self.driverEmail
            : driverEmail // ignore: cast_nullable_to_non_nullable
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
      ),
    );
  }
}
