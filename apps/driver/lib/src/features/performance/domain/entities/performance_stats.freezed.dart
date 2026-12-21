// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'performance_stats.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PerformanceStats {
  int get todayEarningsAmount;
  int get todayCompletedTrips;
  int get totalTrips;
  int get completedTrips;
  int get totalEarningsAmount;
  double get averageRating;
  DriverStanding get standing;
  List<int> get ratingDistribution;

  /// Create a copy of PerformanceStats
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $PerformanceStatsCopyWith<PerformanceStats> get copyWith =>
      _$PerformanceStatsCopyWithImpl<PerformanceStats>(
        this as PerformanceStats,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as PerformanceStats;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is PerformanceStats &&
            (identical(other.todayEarningsAmount, _this.todayEarningsAmount) ||
                other.todayEarningsAmount == _this.todayEarningsAmount) &&
            (identical(other.todayCompletedTrips, _this.todayCompletedTrips) ||
                other.todayCompletedTrips == _this.todayCompletedTrips) &&
            (identical(other.totalTrips, _this.totalTrips) ||
                other.totalTrips == _this.totalTrips) &&
            (identical(other.completedTrips, _this.completedTrips) ||
                other.completedTrips == _this.completedTrips) &&
            (identical(other.totalEarningsAmount, _this.totalEarningsAmount) ||
                other.totalEarningsAmount == _this.totalEarningsAmount) &&
            (identical(other.averageRating, _this.averageRating) ||
                other.averageRating == _this.averageRating) &&
            (identical(other.standing, _this.standing) ||
                other.standing == _this.standing) &&
            const DeepCollectionEquality().equals(
              other.ratingDistribution,
              _this.ratingDistribution,
            ));
  }

  @override
  int get hashCode {
    final _this = this as PerformanceStats;
    return Object.hash(
      runtimeType,
      _this.todayEarningsAmount,
      _this.todayCompletedTrips,
      _this.totalTrips,
      _this.completedTrips,
      _this.totalEarningsAmount,
      _this.averageRating,
      _this.standing,
      const DeepCollectionEquality().hash(_this.ratingDistribution),
    );
  }

  @override
  String toString() {
    final _this = this as PerformanceStats;
    return 'PerformanceStats(todayEarningsAmount: ${_this.todayEarningsAmount}, todayCompletedTrips: ${_this.todayCompletedTrips}, totalTrips: ${_this.totalTrips}, completedTrips: ${_this.completedTrips}, totalEarningsAmount: ${_this.totalEarningsAmount}, averageRating: ${_this.averageRating}, standing: ${_this.standing}, ratingDistribution: ${_this.ratingDistribution})';
  }
}

/// @nodoc
abstract mixin class $PerformanceStatsCopyWith<$Res> {
  factory $PerformanceStatsCopyWith(
    PerformanceStats value,
    $Res Function(PerformanceStats) _then,
  ) = _$PerformanceStatsCopyWithImpl;
  @useResult
  $Res call({
    int todayEarningsAmount,
    int todayCompletedTrips,
    int totalTrips,
    int completedTrips,
    int totalEarningsAmount,
    double averageRating,
    DriverStanding standing,
    List<int> ratingDistribution,
  });

  $DriverStandingCopyWith<$Res> get standing;
}

/// @nodoc
class _$PerformanceStatsCopyWithImpl<$Res>
    implements $PerformanceStatsCopyWith<$Res> {
  _$PerformanceStatsCopyWithImpl(this._self, this._then);

  final PerformanceStats _self;
  final $Res Function(PerformanceStats) _then;

  /// Create a copy of PerformanceStats
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? todayEarningsAmount = null,
    Object? todayCompletedTrips = null,
    Object? totalTrips = null,
    Object? completedTrips = null,
    Object? totalEarningsAmount = null,
    Object? averageRating = null,
    Object? standing = null,
    Object? ratingDistribution = null,
  }) {
    return _then(
      PerformanceStats(
        todayEarningsAmount: null == todayEarningsAmount
            ? _self.todayEarningsAmount
            : todayEarningsAmount // ignore: cast_nullable_to_non_nullable
                  as int,
        todayCompletedTrips: null == todayCompletedTrips
            ? _self.todayCompletedTrips
            : todayCompletedTrips // ignore: cast_nullable_to_non_nullable
                  as int,
        totalTrips: null == totalTrips
            ? _self.totalTrips
            : totalTrips // ignore: cast_nullable_to_non_nullable
                  as int,
        completedTrips: null == completedTrips
            ? _self.completedTrips
            : completedTrips // ignore: cast_nullable_to_non_nullable
                  as int,
        totalEarningsAmount: null == totalEarningsAmount
            ? _self.totalEarningsAmount
            : totalEarningsAmount // ignore: cast_nullable_to_non_nullable
                  as int,
        averageRating: null == averageRating
            ? _self.averageRating
            : averageRating // ignore: cast_nullable_to_non_nullable
                  as double,
        standing: null == standing
            ? _self.standing
            : standing // ignore: cast_nullable_to_non_nullable
                  as DriverStanding,
        ratingDistribution: null == ratingDistribution
            ? _self.ratingDistribution
            : ratingDistribution // ignore: cast_nullable_to_non_nullable
                  as List<int>,
      ),
    );
  }

  /// Create a copy of PerformanceStats
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $DriverStandingCopyWith<$Res> get standing {
    return $DriverStandingCopyWith<$Res>(_self.standing, (value) {
      return _then(_self.copyWith(standing: value));
    });
  }
}

/// @nodoc

class _PerformanceStats implements PerformanceStats {
  const _PerformanceStats({
    required this.todayEarningsAmount,
    required this.todayCompletedTrips,
    required this.totalTrips,
    required this.completedTrips,
    required this.totalEarningsAmount,
    required this.averageRating,
    this.standing = const DriverStanding(),
    List<int> ratingDistribution = const [0, 0, 0, 0, 0],
  }) : _ratingDistribution = ratingDistribution;

  @override
  final int todayEarningsAmount;
  @override
  final int todayCompletedTrips;
  @override
  final int totalTrips;
  @override
  final int completedTrips;
  @override
  final int totalEarningsAmount;
  @override
  final double averageRating;
  @override
  @JsonKey()
  final DriverStanding standing;
  final List<int> _ratingDistribution;
  @override
  @JsonKey()
  List<int> get ratingDistribution {
    if (_ratingDistribution is EqualUnmodifiableListView)
      return _ratingDistribution;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_ratingDistribution);
  }

  /// Create a copy of PerformanceStats
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$PerformanceStatsCopyWith<_PerformanceStats> get copyWith =>
      __$PerformanceStatsCopyWithImpl<_PerformanceStats>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _PerformanceStats &&
            (identical(other.todayEarningsAmount, todayEarningsAmount) ||
                other.todayEarningsAmount == todayEarningsAmount) &&
            (identical(other.todayCompletedTrips, todayCompletedTrips) ||
                other.todayCompletedTrips == todayCompletedTrips) &&
            (identical(other.totalTrips, totalTrips) ||
                other.totalTrips == totalTrips) &&
            (identical(other.completedTrips, completedTrips) ||
                other.completedTrips == completedTrips) &&
            (identical(other.totalEarningsAmount, totalEarningsAmount) ||
                other.totalEarningsAmount == totalEarningsAmount) &&
            (identical(other.averageRating, averageRating) ||
                other.averageRating == averageRating) &&
            (identical(other.standing, standing) ||
                other.standing == standing) &&
            const DeepCollectionEquality().equals(
              other.ratingDistribution,
              _ratingDistribution,
            ));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      todayEarningsAmount,
      todayCompletedTrips,
      totalTrips,
      completedTrips,
      totalEarningsAmount,
      averageRating,
      standing,
      const DeepCollectionEquality().hash(_ratingDistribution),
    );
  }

  @override
  String toString() {
    return 'PerformanceStats(todayEarningsAmount: $todayEarningsAmount, todayCompletedTrips: $todayCompletedTrips, totalTrips: $totalTrips, completedTrips: $completedTrips, totalEarningsAmount: $totalEarningsAmount, averageRating: $averageRating, standing: $standing, ratingDistribution: $ratingDistribution)';
  }
}

/// @nodoc
abstract mixin class _$PerformanceStatsCopyWith<$Res>
    implements $PerformanceStatsCopyWith<$Res> {
  factory _$PerformanceStatsCopyWith(
    _PerformanceStats value,
    $Res Function(_PerformanceStats) _then,
  ) = __$PerformanceStatsCopyWithImpl;
  @override
  @useResult
  $Res call({
    int todayEarningsAmount,
    int todayCompletedTrips,
    int totalTrips,
    int completedTrips,
    int totalEarningsAmount,
    double averageRating,
    DriverStanding standing,
    List<int> ratingDistribution,
  });

  @override
  $DriverStandingCopyWith<$Res> get standing;
}

/// @nodoc
class __$PerformanceStatsCopyWithImpl<$Res>
    implements _$PerformanceStatsCopyWith<$Res> {
  __$PerformanceStatsCopyWithImpl(this._self, this._then);

  final _PerformanceStats _self;
  final $Res Function(_PerformanceStats) _then;

  /// Create a copy of PerformanceStats
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? todayEarningsAmount = null,
    Object? todayCompletedTrips = null,
    Object? totalTrips = null,
    Object? completedTrips = null,
    Object? totalEarningsAmount = null,
    Object? averageRating = null,
    Object? standing = null,
    Object? ratingDistribution = null,
  }) {
    return _then(
      _PerformanceStats(
        todayEarningsAmount: null == todayEarningsAmount
            ? _self.todayEarningsAmount
            : todayEarningsAmount // ignore: cast_nullable_to_non_nullable
                  as int,
        todayCompletedTrips: null == todayCompletedTrips
            ? _self.todayCompletedTrips
            : todayCompletedTrips // ignore: cast_nullable_to_non_nullable
                  as int,
        totalTrips: null == totalTrips
            ? _self.totalTrips
            : totalTrips // ignore: cast_nullable_to_non_nullable
                  as int,
        completedTrips: null == completedTrips
            ? _self.completedTrips
            : completedTrips // ignore: cast_nullable_to_non_nullable
                  as int,
        totalEarningsAmount: null == totalEarningsAmount
            ? _self.totalEarningsAmount
            : totalEarningsAmount // ignore: cast_nullable_to_non_nullable
                  as int,
        averageRating: null == averageRating
            ? _self.averageRating
            : averageRating // ignore: cast_nullable_to_non_nullable
                  as double,
        standing: null == standing
            ? _self.standing
            : standing // ignore: cast_nullable_to_non_nullable
                  as DriverStanding,
        ratingDistribution: null == ratingDistribution
            ? _self._ratingDistribution
            : ratingDistribution // ignore: cast_nullable_to_non_nullable
                  as List<int>,
      ),
    );
  }

  /// Create a copy of PerformanceStats
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $DriverStandingCopyWith<$Res> get standing {
    return $DriverStandingCopyWith<$Res>(_self.standing, (value) {
      return _then(_self.copyWith(standing: value));
    });
  }
}

/// @nodoc
mixin _$DriverStanding {
  int get settledTrips;
  int get driverFaultCancellations;
  int get passengerFaultCancellations;
  int get systemFaultCancellations;
  int get noFaultCancellations;
  int get safetyRelatedCancellations;
  int get pendingReviewCancellations;
  int get adminOverrideCancellations;
  double get completionRatePercent;
  double get driverFaultCancellationRatePercent;

  /// Create a copy of DriverStanding
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DriverStandingCopyWith<DriverStanding> get copyWith =>
      _$DriverStandingCopyWithImpl<DriverStanding>(
        this as DriverStanding,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as DriverStanding;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is DriverStanding &&
            (identical(other.settledTrips, _this.settledTrips) ||
                other.settledTrips == _this.settledTrips) &&
            (identical(
                  other.driverFaultCancellations,
                  _this.driverFaultCancellations,
                ) ||
                other.driverFaultCancellations ==
                    _this.driverFaultCancellations) &&
            (identical(
                  other.passengerFaultCancellations,
                  _this.passengerFaultCancellations,
                ) ||
                other.passengerFaultCancellations ==
                    _this.passengerFaultCancellations) &&
            (identical(
                  other.systemFaultCancellations,
                  _this.systemFaultCancellations,
                ) ||
                other.systemFaultCancellations ==
                    _this.systemFaultCancellations) &&
            (identical(
                  other.noFaultCancellations,
                  _this.noFaultCancellations,
                ) ||
                other.noFaultCancellations == _this.noFaultCancellations) &&
            (identical(
                  other.safetyRelatedCancellations,
                  _this.safetyRelatedCancellations,
                ) ||
                other.safetyRelatedCancellations ==
                    _this.safetyRelatedCancellations) &&
            (identical(
                  other.pendingReviewCancellations,
                  _this.pendingReviewCancellations,
                ) ||
                other.pendingReviewCancellations ==
                    _this.pendingReviewCancellations) &&
            (identical(
                  other.adminOverrideCancellations,
                  _this.adminOverrideCancellations,
                ) ||
                other.adminOverrideCancellations ==
                    _this.adminOverrideCancellations) &&
            (identical(
                  other.completionRatePercent,
                  _this.completionRatePercent,
                ) ||
                other.completionRatePercent == _this.completionRatePercent) &&
            (identical(
                  other.driverFaultCancellationRatePercent,
                  _this.driverFaultCancellationRatePercent,
                ) ||
                other.driverFaultCancellationRatePercent ==
                    _this.driverFaultCancellationRatePercent));
  }

  @override
  int get hashCode {
    final _this = this as DriverStanding;
    return Object.hash(
      runtimeType,
      _this.settledTrips,
      _this.driverFaultCancellations,
      _this.passengerFaultCancellations,
      _this.systemFaultCancellations,
      _this.noFaultCancellations,
      _this.safetyRelatedCancellations,
      _this.pendingReviewCancellations,
      _this.adminOverrideCancellations,
      _this.completionRatePercent,
      _this.driverFaultCancellationRatePercent,
    );
  }

  @override
  String toString() {
    final _this = this as DriverStanding;
    return 'DriverStanding(settledTrips: ${_this.settledTrips}, driverFaultCancellations: ${_this.driverFaultCancellations}, passengerFaultCancellations: ${_this.passengerFaultCancellations}, systemFaultCancellations: ${_this.systemFaultCancellations}, noFaultCancellations: ${_this.noFaultCancellations}, safetyRelatedCancellations: ${_this.safetyRelatedCancellations}, pendingReviewCancellations: ${_this.pendingReviewCancellations}, adminOverrideCancellations: ${_this.adminOverrideCancellations}, completionRatePercent: ${_this.completionRatePercent}, driverFaultCancellationRatePercent: ${_this.driverFaultCancellationRatePercent})';
  }
}

/// @nodoc
abstract mixin class $DriverStandingCopyWith<$Res> {
  factory $DriverStandingCopyWith(
    DriverStanding value,
    $Res Function(DriverStanding) _then,
  ) = _$DriverStandingCopyWithImpl;
  @useResult
  $Res call({
    int settledTrips,
    int driverFaultCancellations,
    int passengerFaultCancellations,
    int systemFaultCancellations,
    int noFaultCancellations,
    int safetyRelatedCancellations,
    int pendingReviewCancellations,
    int adminOverrideCancellations,
    double completionRatePercent,
    double driverFaultCancellationRatePercent,
  });
}

/// @nodoc
class _$DriverStandingCopyWithImpl<$Res>
    implements $DriverStandingCopyWith<$Res> {
  _$DriverStandingCopyWithImpl(this._self, this._then);

  final DriverStanding _self;
  final $Res Function(DriverStanding) _then;

  /// Create a copy of DriverStanding
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? settledTrips = null,
    Object? driverFaultCancellations = null,
    Object? passengerFaultCancellations = null,
    Object? systemFaultCancellations = null,
    Object? noFaultCancellations = null,
    Object? safetyRelatedCancellations = null,
    Object? pendingReviewCancellations = null,
    Object? adminOverrideCancellations = null,
    Object? completionRatePercent = null,
    Object? driverFaultCancellationRatePercent = null,
  }) {
    return _then(
      DriverStanding(
        settledTrips: null == settledTrips
            ? _self.settledTrips
            : settledTrips // ignore: cast_nullable_to_non_nullable
                  as int,
        driverFaultCancellations: null == driverFaultCancellations
            ? _self.driverFaultCancellations
            : driverFaultCancellations // ignore: cast_nullable_to_non_nullable
                  as int,
        passengerFaultCancellations: null == passengerFaultCancellations
            ? _self.passengerFaultCancellations
            : passengerFaultCancellations // ignore: cast_nullable_to_non_nullable
                  as int,
        systemFaultCancellations: null == systemFaultCancellations
            ? _self.systemFaultCancellations
            : systemFaultCancellations // ignore: cast_nullable_to_non_nullable
                  as int,
        noFaultCancellations: null == noFaultCancellations
            ? _self.noFaultCancellations
            : noFaultCancellations // ignore: cast_nullable_to_non_nullable
                  as int,
        safetyRelatedCancellations: null == safetyRelatedCancellations
            ? _self.safetyRelatedCancellations
            : safetyRelatedCancellations // ignore: cast_nullable_to_non_nullable
                  as int,
        pendingReviewCancellations: null == pendingReviewCancellations
            ? _self.pendingReviewCancellations
            : pendingReviewCancellations // ignore: cast_nullable_to_non_nullable
                  as int,
        adminOverrideCancellations: null == adminOverrideCancellations
            ? _self.adminOverrideCancellations
            : adminOverrideCancellations // ignore: cast_nullable_to_non_nullable
                  as int,
        completionRatePercent: null == completionRatePercent
            ? _self.completionRatePercent
            : completionRatePercent // ignore: cast_nullable_to_non_nullable
                  as double,
        driverFaultCancellationRatePercent:
            null == driverFaultCancellationRatePercent
            ? _self.driverFaultCancellationRatePercent
            : driverFaultCancellationRatePercent // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}

/// @nodoc

class _DriverStanding implements DriverStanding {
  const _DriverStanding({
    this.settledTrips = 0,
    this.driverFaultCancellations = 0,
    this.passengerFaultCancellations = 0,
    this.systemFaultCancellations = 0,
    this.noFaultCancellations = 0,
    this.safetyRelatedCancellations = 0,
    this.pendingReviewCancellations = 0,
    this.adminOverrideCancellations = 0,
    this.completionRatePercent = 0,
    this.driverFaultCancellationRatePercent = 0,
  });

  @override
  @JsonKey()
  final int settledTrips;
  @override
  @JsonKey()
  final int driverFaultCancellations;
  @override
  @JsonKey()
  final int passengerFaultCancellations;
  @override
  @JsonKey()
  final int systemFaultCancellations;
  @override
  @JsonKey()
  final int noFaultCancellations;
  @override
  @JsonKey()
  final int safetyRelatedCancellations;
  @override
  @JsonKey()
  final int pendingReviewCancellations;
  @override
  @JsonKey()
  final int adminOverrideCancellations;
  @override
  @JsonKey()
  final double completionRatePercent;
  @override
  @JsonKey()
  final double driverFaultCancellationRatePercent;

  /// Create a copy of DriverStanding
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$DriverStandingCopyWith<_DriverStanding> get copyWith =>
      __$DriverStandingCopyWithImpl<_DriverStanding>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _DriverStanding &&
            (identical(other.settledTrips, settledTrips) ||
                other.settledTrips == settledTrips) &&
            (identical(
                  other.driverFaultCancellations,
                  driverFaultCancellations,
                ) ||
                other.driverFaultCancellations == driverFaultCancellations) &&
            (identical(
                  other.passengerFaultCancellations,
                  passengerFaultCancellations,
                ) ||
                other.passengerFaultCancellations ==
                    passengerFaultCancellations) &&
            (identical(
                  other.systemFaultCancellations,
                  systemFaultCancellations,
                ) ||
                other.systemFaultCancellations == systemFaultCancellations) &&
            (identical(other.noFaultCancellations, noFaultCancellations) ||
                other.noFaultCancellations == noFaultCancellations) &&
            (identical(
                  other.safetyRelatedCancellations,
                  safetyRelatedCancellations,
                ) ||
                other.safetyRelatedCancellations ==
                    safetyRelatedCancellations) &&
            (identical(
                  other.pendingReviewCancellations,
                  pendingReviewCancellations,
                ) ||
                other.pendingReviewCancellations ==
                    pendingReviewCancellations) &&
            (identical(
                  other.adminOverrideCancellations,
                  adminOverrideCancellations,
                ) ||
                other.adminOverrideCancellations ==
                    adminOverrideCancellations) &&
            (identical(other.completionRatePercent, completionRatePercent) ||
                other.completionRatePercent == completionRatePercent) &&
            (identical(
                  other.driverFaultCancellationRatePercent,
                  driverFaultCancellationRatePercent,
                ) ||
                other.driverFaultCancellationRatePercent ==
                    driverFaultCancellationRatePercent));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      settledTrips,
      driverFaultCancellations,
      passengerFaultCancellations,
      systemFaultCancellations,
      noFaultCancellations,
      safetyRelatedCancellations,
      pendingReviewCancellations,
      adminOverrideCancellations,
      completionRatePercent,
      driverFaultCancellationRatePercent,
    );
  }

  @override
  String toString() {
    return 'DriverStanding(settledTrips: $settledTrips, driverFaultCancellations: $driverFaultCancellations, passengerFaultCancellations: $passengerFaultCancellations, systemFaultCancellations: $systemFaultCancellations, noFaultCancellations: $noFaultCancellations, safetyRelatedCancellations: $safetyRelatedCancellations, pendingReviewCancellations: $pendingReviewCancellations, adminOverrideCancellations: $adminOverrideCancellations, completionRatePercent: $completionRatePercent, driverFaultCancellationRatePercent: $driverFaultCancellationRatePercent)';
  }
}

/// @nodoc
abstract mixin class _$DriverStandingCopyWith<$Res>
    implements $DriverStandingCopyWith<$Res> {
  factory _$DriverStandingCopyWith(
    _DriverStanding value,
    $Res Function(_DriverStanding) _then,
  ) = __$DriverStandingCopyWithImpl;
  @override
  @useResult
  $Res call({
    int settledTrips,
    int driverFaultCancellations,
    int passengerFaultCancellations,
    int systemFaultCancellations,
    int noFaultCancellations,
    int safetyRelatedCancellations,
    int pendingReviewCancellations,
    int adminOverrideCancellations,
    double completionRatePercent,
    double driverFaultCancellationRatePercent,
  });
}

/// @nodoc
class __$DriverStandingCopyWithImpl<$Res>
    implements _$DriverStandingCopyWith<$Res> {
  __$DriverStandingCopyWithImpl(this._self, this._then);

  final _DriverStanding _self;
  final $Res Function(_DriverStanding) _then;

  /// Create a copy of DriverStanding
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? settledTrips = null,
    Object? driverFaultCancellations = null,
    Object? passengerFaultCancellations = null,
    Object? systemFaultCancellations = null,
    Object? noFaultCancellations = null,
    Object? safetyRelatedCancellations = null,
    Object? pendingReviewCancellations = null,
    Object? adminOverrideCancellations = null,
    Object? completionRatePercent = null,
    Object? driverFaultCancellationRatePercent = null,
  }) {
    return _then(
      _DriverStanding(
        settledTrips: null == settledTrips
            ? _self.settledTrips
            : settledTrips // ignore: cast_nullable_to_non_nullable
                  as int,
        driverFaultCancellations: null == driverFaultCancellations
            ? _self.driverFaultCancellations
            : driverFaultCancellations // ignore: cast_nullable_to_non_nullable
                  as int,
        passengerFaultCancellations: null == passengerFaultCancellations
            ? _self.passengerFaultCancellations
            : passengerFaultCancellations // ignore: cast_nullable_to_non_nullable
                  as int,
        systemFaultCancellations: null == systemFaultCancellations
            ? _self.systemFaultCancellations
            : systemFaultCancellations // ignore: cast_nullable_to_non_nullable
                  as int,
        noFaultCancellations: null == noFaultCancellations
            ? _self.noFaultCancellations
            : noFaultCancellations // ignore: cast_nullable_to_non_nullable
                  as int,
        safetyRelatedCancellations: null == safetyRelatedCancellations
            ? _self.safetyRelatedCancellations
            : safetyRelatedCancellations // ignore: cast_nullable_to_non_nullable
                  as int,
        pendingReviewCancellations: null == pendingReviewCancellations
            ? _self.pendingReviewCancellations
            : pendingReviewCancellations // ignore: cast_nullable_to_non_nullable
                  as int,
        adminOverrideCancellations: null == adminOverrideCancellations
            ? _self.adminOverrideCancellations
            : adminOverrideCancellations // ignore: cast_nullable_to_non_nullable
                  as int,
        completionRatePercent: null == completionRatePercent
            ? _self.completionRatePercent
            : completionRatePercent // ignore: cast_nullable_to_non_nullable
                  as double,
        driverFaultCancellationRatePercent:
            null == driverFaultCancellationRatePercent
            ? _self.driverFaultCancellationRatePercent
            : driverFaultCancellationRatePercent // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }
}
