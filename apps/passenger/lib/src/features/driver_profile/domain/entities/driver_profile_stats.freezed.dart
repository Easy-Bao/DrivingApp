// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'driver_profile_stats.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DriverProfileStats {
  int get completedTrips;
  double get averageRating;
  int get ratingCount;
  bool get isVerified;
  DateTime? get drivingSince;

  /// Create a copy of DriverProfileStats
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DriverProfileStatsCopyWith<DriverProfileStats> get copyWith =>
      _$DriverProfileStatsCopyWithImpl<DriverProfileStats>(
        this as DriverProfileStats,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as DriverProfileStats;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is DriverProfileStats &&
            (identical(other.completedTrips, _this.completedTrips) ||
                other.completedTrips == _this.completedTrips) &&
            (identical(other.averageRating, _this.averageRating) ||
                other.averageRating == _this.averageRating) &&
            (identical(other.ratingCount, _this.ratingCount) ||
                other.ratingCount == _this.ratingCount) &&
            (identical(other.isVerified, _this.isVerified) ||
                other.isVerified == _this.isVerified) &&
            (identical(other.drivingSince, _this.drivingSince) ||
                other.drivingSince == _this.drivingSince));
  }

  @override
  int get hashCode {
    final _this = this as DriverProfileStats;
    return Object.hash(
      runtimeType,
      _this.completedTrips,
      _this.averageRating,
      _this.ratingCount,
      _this.isVerified,
      _this.drivingSince,
    );
  }

  @override
  String toString() {
    final _this = this as DriverProfileStats;
    return 'DriverProfileStats(completedTrips: ${_this.completedTrips}, averageRating: ${_this.averageRating}, ratingCount: ${_this.ratingCount}, isVerified: ${_this.isVerified}, drivingSince: ${_this.drivingSince})';
  }
}

/// @nodoc
abstract mixin class $DriverProfileStatsCopyWith<$Res> {
  factory $DriverProfileStatsCopyWith(
    DriverProfileStats value,
    $Res Function(DriverProfileStats) _then,
  ) = _$DriverProfileStatsCopyWithImpl;
  @useResult
  $Res call({
    int completedTrips,
    double averageRating,
    int ratingCount,
    bool isVerified,
    DateTime? drivingSince,
  });
}

/// @nodoc
class _$DriverProfileStatsCopyWithImpl<$Res>
    implements $DriverProfileStatsCopyWith<$Res> {
  _$DriverProfileStatsCopyWithImpl(this._self, this._then);

  final DriverProfileStats _self;
  final $Res Function(DriverProfileStats) _then;

  /// Create a copy of DriverProfileStats
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? completedTrips = null,
    Object? averageRating = null,
    Object? ratingCount = null,
    Object? isVerified = null,
    Object? drivingSince = freezed,
  }) {
    return _then(
      DriverProfileStats(
        completedTrips: null == completedTrips
            ? _self.completedTrips
            : completedTrips // ignore: cast_nullable_to_non_nullable
                  as int,
        averageRating: null == averageRating
            ? _self.averageRating
            : averageRating // ignore: cast_nullable_to_non_nullable
                  as double,
        ratingCount: null == ratingCount
            ? _self.ratingCount
            : ratingCount // ignore: cast_nullable_to_non_nullable
                  as int,
        isVerified: null == isVerified
            ? _self.isVerified
            : isVerified // ignore: cast_nullable_to_non_nullable
                  as bool,
        drivingSince: freezed == drivingSince
            ? _self.drivingSince
            : drivingSince // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc

class _DriverProfileStats implements DriverProfileStats {
  const _DriverProfileStats({
    required this.completedTrips,
    this.averageRating = 0,
    this.ratingCount = 0,
    this.isVerified = false,
    this.drivingSince,
  });

  @override
  final int completedTrips;
  @override
  @JsonKey()
  final double averageRating;
  @override
  @JsonKey()
  final int ratingCount;
  @override
  @JsonKey()
  final bool isVerified;
  @override
  final DateTime? drivingSince;

  /// Create a copy of DriverProfileStats
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$DriverProfileStatsCopyWith<_DriverProfileStats> get copyWith =>
      __$DriverProfileStatsCopyWithImpl<_DriverProfileStats>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _DriverProfileStats &&
            (identical(other.completedTrips, completedTrips) ||
                other.completedTrips == completedTrips) &&
            (identical(other.averageRating, averageRating) ||
                other.averageRating == averageRating) &&
            (identical(other.ratingCount, ratingCount) ||
                other.ratingCount == ratingCount) &&
            (identical(other.isVerified, isVerified) ||
                other.isVerified == isVerified) &&
            (identical(other.drivingSince, drivingSince) ||
                other.drivingSince == drivingSince));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      completedTrips,
      averageRating,
      ratingCount,
      isVerified,
      drivingSince,
    );
  }

  @override
  String toString() {
    return 'DriverProfileStats(completedTrips: $completedTrips, averageRating: $averageRating, ratingCount: $ratingCount, isVerified: $isVerified, drivingSince: $drivingSince)';
  }
}

/// @nodoc
abstract mixin class _$DriverProfileStatsCopyWith<$Res>
    implements $DriverProfileStatsCopyWith<$Res> {
  factory _$DriverProfileStatsCopyWith(
    _DriverProfileStats value,
    $Res Function(_DriverProfileStats) _then,
  ) = __$DriverProfileStatsCopyWithImpl;
  @override
  @useResult
  $Res call({
    int completedTrips,
    double averageRating,
    int ratingCount,
    bool isVerified,
    DateTime? drivingSince,
  });
}

/// @nodoc
class __$DriverProfileStatsCopyWithImpl<$Res>
    implements _$DriverProfileStatsCopyWith<$Res> {
  __$DriverProfileStatsCopyWithImpl(this._self, this._then);

  final _DriverProfileStats _self;
  final $Res Function(_DriverProfileStats) _then;

  /// Create a copy of DriverProfileStats
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? completedTrips = null,
    Object? averageRating = null,
    Object? ratingCount = null,
    Object? isVerified = null,
    Object? drivingSince = freezed,
  }) {
    return _then(
      _DriverProfileStats(
        completedTrips: null == completedTrips
            ? _self.completedTrips
            : completedTrips // ignore: cast_nullable_to_non_nullable
                  as int,
        averageRating: null == averageRating
            ? _self.averageRating
            : averageRating // ignore: cast_nullable_to_non_nullable
                  as double,
        ratingCount: null == ratingCount
            ? _self.ratingCount
            : ratingCount // ignore: cast_nullable_to_non_nullable
                  as int,
        isVerified: null == isVerified
            ? _self.isVerified
            : isVerified // ignore: cast_nullable_to_non_nullable
                  as bool,
        drivingSince: freezed == drivingSince
            ? _self.drivingSince
            : drivingSince // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}
