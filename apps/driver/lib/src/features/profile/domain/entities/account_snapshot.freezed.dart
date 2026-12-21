// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'account_snapshot.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AccountSnapshot {
  String get name;
  String get phone;
  String get email;
  String get vehicleType;
  String get plateNumber;
  String get ratingLabel;
  int get totalTrips;
  int get completedTrips;
  double get lifetimeEarnings;
  double get averageRating;

  /// Create a copy of AccountSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $AccountSnapshotCopyWith<AccountSnapshot> get copyWith =>
      _$AccountSnapshotCopyWithImpl<AccountSnapshot>(
        this as AccountSnapshot,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as AccountSnapshot;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is AccountSnapshot &&
            (identical(other.name, _this.name) || other.name == _this.name) &&
            (identical(other.phone, _this.phone) ||
                other.phone == _this.phone) &&
            (identical(other.email, _this.email) ||
                other.email == _this.email) &&
            (identical(other.vehicleType, _this.vehicleType) ||
                other.vehicleType == _this.vehicleType) &&
            (identical(other.plateNumber, _this.plateNumber) ||
                other.plateNumber == _this.plateNumber) &&
            (identical(other.ratingLabel, _this.ratingLabel) ||
                other.ratingLabel == _this.ratingLabel) &&
            (identical(other.totalTrips, _this.totalTrips) ||
                other.totalTrips == _this.totalTrips) &&
            (identical(other.completedTrips, _this.completedTrips) ||
                other.completedTrips == _this.completedTrips) &&
            (identical(other.lifetimeEarnings, _this.lifetimeEarnings) ||
                other.lifetimeEarnings == _this.lifetimeEarnings) &&
            (identical(other.averageRating, _this.averageRating) ||
                other.averageRating == _this.averageRating));
  }

  @override
  int get hashCode {
    final _this = this as AccountSnapshot;
    return Object.hash(
      runtimeType,
      _this.name,
      _this.phone,
      _this.email,
      _this.vehicleType,
      _this.plateNumber,
      _this.ratingLabel,
      _this.totalTrips,
      _this.completedTrips,
      _this.lifetimeEarnings,
      _this.averageRating,
    );
  }

  @override
  String toString() {
    final _this = this as AccountSnapshot;
    return 'AccountSnapshot(name: ${_this.name}, phone: ${_this.phone}, email: ${_this.email}, vehicleType: ${_this.vehicleType}, plateNumber: ${_this.plateNumber}, ratingLabel: ${_this.ratingLabel}, totalTrips: ${_this.totalTrips}, completedTrips: ${_this.completedTrips}, lifetimeEarnings: ${_this.lifetimeEarnings}, averageRating: ${_this.averageRating})';
  }
}

/// @nodoc
abstract mixin class $AccountSnapshotCopyWith<$Res> {
  factory $AccountSnapshotCopyWith(
    AccountSnapshot value,
    $Res Function(AccountSnapshot) _then,
  ) = _$AccountSnapshotCopyWithImpl;
  @useResult
  $Res call({
    String name,
    String phone,
    String email,
    String vehicleType,
    String plateNumber,
    String ratingLabel,
    int totalTrips,
    int completedTrips,
    double lifetimeEarnings,
    double averageRating,
  });
}

/// @nodoc
class _$AccountSnapshotCopyWithImpl<$Res>
    implements $AccountSnapshotCopyWith<$Res> {
  _$AccountSnapshotCopyWithImpl(this._self, this._then);

  final AccountSnapshot _self;
  final $Res Function(AccountSnapshot) _then;

  /// Create a copy of AccountSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? name = null,
    Object? phone = null,
    Object? email = null,
    Object? vehicleType = null,
    Object? plateNumber = null,
    Object? ratingLabel = null,
    Object? totalTrips = null,
    Object? completedTrips = null,
    Object? lifetimeEarnings = null,
    Object? averageRating = null,
  }) {
    return _then(
      AccountSnapshot(
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        phone: null == phone
            ? _self.phone
            : phone // ignore: cast_nullable_to_non_nullable
                  as String,
        email: null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
        vehicleType: null == vehicleType
            ? _self.vehicleType
            : vehicleType // ignore: cast_nullable_to_non_nullable
                  as String,
        plateNumber: null == plateNumber
            ? _self.plateNumber
            : plateNumber // ignore: cast_nullable_to_non_nullable
                  as String,
        ratingLabel: null == ratingLabel
            ? _self.ratingLabel
            : ratingLabel // ignore: cast_nullable_to_non_nullable
                  as String,
        totalTrips: null == totalTrips
            ? _self.totalTrips
            : totalTrips // ignore: cast_nullable_to_non_nullable
                  as int,
        completedTrips: null == completedTrips
            ? _self.completedTrips
            : completedTrips // ignore: cast_nullable_to_non_nullable
                  as int,
        lifetimeEarnings: null == lifetimeEarnings
            ? _self.lifetimeEarnings
            : lifetimeEarnings // ignore: cast_nullable_to_non_nullable
                  as double,
        averageRating: null == averageRating
            ? _self.averageRating
            : averageRating // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc

class _AccountSnapshot extends AccountSnapshot {
  const _AccountSnapshot({
    this.name = '',
    this.phone = '',
    this.email = '',
    this.vehicleType = '',
    this.plateNumber = '',
    this.ratingLabel = '—',
    this.totalTrips = 0,
    this.completedTrips = 0,
    this.lifetimeEarnings = 0,
    this.averageRating = 0,
  }) : super._();

  @override
  @JsonKey()
  final String name;
  @override
  @JsonKey()
  final String phone;
  @override
  @JsonKey()
  final String email;
  @override
  @JsonKey()
  final String vehicleType;
  @override
  @JsonKey()
  final String plateNumber;
  @override
  @JsonKey()
  final String ratingLabel;
  @override
  @JsonKey()
  final int totalTrips;
  @override
  @JsonKey()
  final int completedTrips;
  @override
  @JsonKey()
  final double lifetimeEarnings;
  @override
  @JsonKey()
  final double averageRating;

  /// Create a copy of AccountSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$AccountSnapshotCopyWith<_AccountSnapshot> get copyWith =>
      __$AccountSnapshotCopyWithImpl<_AccountSnapshot>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _AccountSnapshot &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.phone, phone) || other.phone == phone) &&
            (identical(other.email, email) || other.email == email) &&
            (identical(other.vehicleType, vehicleType) ||
                other.vehicleType == vehicleType) &&
            (identical(other.plateNumber, plateNumber) ||
                other.plateNumber == plateNumber) &&
            (identical(other.ratingLabel, ratingLabel) ||
                other.ratingLabel == ratingLabel) &&
            (identical(other.totalTrips, totalTrips) ||
                other.totalTrips == totalTrips) &&
            (identical(other.completedTrips, completedTrips) ||
                other.completedTrips == completedTrips) &&
            (identical(other.lifetimeEarnings, lifetimeEarnings) ||
                other.lifetimeEarnings == lifetimeEarnings) &&
            (identical(other.averageRating, averageRating) ||
                other.averageRating == averageRating));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      name,
      phone,
      email,
      vehicleType,
      plateNumber,
      ratingLabel,
      totalTrips,
      completedTrips,
      lifetimeEarnings,
      averageRating,
    );
  }

  @override
  String toString() {
    return 'AccountSnapshot(name: $name, phone: $phone, email: $email, vehicleType: $vehicleType, plateNumber: $plateNumber, ratingLabel: $ratingLabel, totalTrips: $totalTrips, completedTrips: $completedTrips, lifetimeEarnings: $lifetimeEarnings, averageRating: $averageRating)';
  }
}

/// @nodoc
abstract mixin class _$AccountSnapshotCopyWith<$Res>
    implements $AccountSnapshotCopyWith<$Res> {
  factory _$AccountSnapshotCopyWith(
    _AccountSnapshot value,
    $Res Function(_AccountSnapshot) _then,
  ) = __$AccountSnapshotCopyWithImpl;
  @override
  @useResult
  $Res call({
    String name,
    String phone,
    String email,
    String vehicleType,
    String plateNumber,
    String ratingLabel,
    int totalTrips,
    int completedTrips,
    double lifetimeEarnings,
    double averageRating,
  });
}

/// @nodoc
class __$AccountSnapshotCopyWithImpl<$Res>
    implements _$AccountSnapshotCopyWith<$Res> {
  __$AccountSnapshotCopyWithImpl(this._self, this._then);

  final _AccountSnapshot _self;
  final $Res Function(_AccountSnapshot) _then;

  /// Create a copy of AccountSnapshot
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? name = null,
    Object? phone = null,
    Object? email = null,
    Object? vehicleType = null,
    Object? plateNumber = null,
    Object? ratingLabel = null,
    Object? totalTrips = null,
    Object? completedTrips = null,
    Object? lifetimeEarnings = null,
    Object? averageRating = null,
  }) {
    return _then(
      _AccountSnapshot(
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        phone: null == phone
            ? _self.phone
            : phone // ignore: cast_nullable_to_non_nullable
                  as String,
        email: null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
        vehicleType: null == vehicleType
            ? _self.vehicleType
            : vehicleType // ignore: cast_nullable_to_non_nullable
                  as String,
        plateNumber: null == plateNumber
            ? _self.plateNumber
            : plateNumber // ignore: cast_nullable_to_non_nullable
                  as String,
        ratingLabel: null == ratingLabel
            ? _self.ratingLabel
            : ratingLabel // ignore: cast_nullable_to_non_nullable
                  as String,
        totalTrips: null == totalTrips
            ? _self.totalTrips
            : totalTrips // ignore: cast_nullable_to_non_nullable
                  as int,
        completedTrips: null == completedTrips
            ? _self.completedTrips
            : completedTrips // ignore: cast_nullable_to_non_nullable
                  as int,
        lifetimeEarnings: null == lifetimeEarnings
            ? _self.lifetimeEarnings
            : lifetimeEarnings // ignore: cast_nullable_to_non_nullable
                  as double,
        averageRating: null == averageRating
            ? _self.averageRating
            : averageRating // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}
