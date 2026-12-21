// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'dashboard_stats.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DashboardStats {
  double get earnings;
  int get completedTrips;

  /// Create a copy of DashboardStats
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DashboardStatsCopyWith<DashboardStats> get copyWith =>
      _$DashboardStatsCopyWithImpl<DashboardStats>(
        this as DashboardStats,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as DashboardStats;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is DashboardStats &&
            (identical(other.earnings, _this.earnings) ||
                other.earnings == _this.earnings) &&
            (identical(other.completedTrips, _this.completedTrips) ||
                other.completedTrips == _this.completedTrips));
  }

  @override
  int get hashCode {
    final _this = this as DashboardStats;
    return Object.hash(runtimeType, _this.earnings, _this.completedTrips);
  }

  @override
  String toString() {
    final _this = this as DashboardStats;
    return 'DashboardStats(earnings: ${_this.earnings}, completedTrips: ${_this.completedTrips})';
  }
}

/// @nodoc
abstract mixin class $DashboardStatsCopyWith<$Res> {
  factory $DashboardStatsCopyWith(
    DashboardStats value,
    $Res Function(DashboardStats) _then,
  ) = _$DashboardStatsCopyWithImpl;
  @useResult
  $Res call({double earnings, int completedTrips});
}

/// @nodoc
class _$DashboardStatsCopyWithImpl<$Res>
    implements $DashboardStatsCopyWith<$Res> {
  _$DashboardStatsCopyWithImpl(this._self, this._then);

  final DashboardStats _self;
  final $Res Function(DashboardStats) _then;

  /// Create a copy of DashboardStats
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? earnings = null, Object? completedTrips = null}) {
    return _then(
      DashboardStats(
        earnings: null == earnings
            ? _self.earnings
            : earnings // ignore: cast_nullable_to_non_nullable
                  as double,
        completedTrips: null == completedTrips
            ? _self.completedTrips
            : completedTrips // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class _DashboardStats implements DashboardStats {
  const _DashboardStats({required this.earnings, required this.completedTrips});

  @override
  final double earnings;
  @override
  final int completedTrips;

  /// Create a copy of DashboardStats
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$DashboardStatsCopyWith<_DashboardStats> get copyWith =>
      __$DashboardStatsCopyWithImpl<_DashboardStats>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _DashboardStats &&
            (identical(other.earnings, earnings) ||
                other.earnings == earnings) &&
            (identical(other.completedTrips, completedTrips) ||
                other.completedTrips == completedTrips));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, earnings, completedTrips);
  }

  @override
  String toString() {
    return 'DashboardStats(earnings: $earnings, completedTrips: $completedTrips)';
  }
}

/// @nodoc
abstract mixin class _$DashboardStatsCopyWith<$Res>
    implements $DashboardStatsCopyWith<$Res> {
  factory _$DashboardStatsCopyWith(
    _DashboardStats value,
    $Res Function(_DashboardStats) _then,
  ) = __$DashboardStatsCopyWithImpl;
  @override
  @useResult
  $Res call({double earnings, int completedTrips});
}

/// @nodoc
class __$DashboardStatsCopyWithImpl<$Res>
    implements _$DashboardStatsCopyWith<$Res> {
  __$DashboardStatsCopyWithImpl(this._self, this._then);

  final _DashboardStats _self;
  final $Res Function(_DashboardStats) _then;

  /// Create a copy of DashboardStats
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? earnings = null, Object? completedTrips = null}) {
    return _then(
      _DashboardStats(
        earnings: null == earnings
            ? _self.earnings
            : earnings // ignore: cast_nullable_to_non_nullable
                  as double,
        completedTrips: null == completedTrips
            ? _self.completedTrips
            : completedTrips // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}
