// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'dashboard_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DashboardState {
  bool get isOnline;
  bool get isLoadingStats;
  bool get hasLoadedStats;
  double get earnings;
  int get completedTrips;
  String? get errorMessage;
  String? get statsErrorMessage;
  String? get vehicleType;
  List<RideSnapshot> get activeRides;
  List<Map<String, dynamic>> get activeBids;
  List<Map<String, dynamic>> get submittedOffers;
  bool get isLoadingDispatch;

  /// Create a copy of DashboardState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DashboardStateCopyWith<DashboardState> get copyWith =>
      _$DashboardStateCopyWithImpl<DashboardState>(
        this as DashboardState,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as DashboardState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is DashboardState &&
            (identical(other.isOnline, _this.isOnline) ||
                other.isOnline == _this.isOnline) &&
            (identical(other.isLoadingStats, _this.isLoadingStats) ||
                other.isLoadingStats == _this.isLoadingStats) &&
            (identical(other.hasLoadedStats, _this.hasLoadedStats) ||
                other.hasLoadedStats == _this.hasLoadedStats) &&
            (identical(other.earnings, _this.earnings) ||
                other.earnings == _this.earnings) &&
            (identical(other.completedTrips, _this.completedTrips) ||
                other.completedTrips == _this.completedTrips) &&
            (identical(other.errorMessage, _this.errorMessage) ||
                other.errorMessage == _this.errorMessage) &&
            (identical(other.statsErrorMessage, _this.statsErrorMessage) ||
                other.statsErrorMessage == _this.statsErrorMessage) &&
            (identical(other.vehicleType, _this.vehicleType) ||
                other.vehicleType == _this.vehicleType) &&
            const DeepCollectionEquality().equals(
              other.activeRides,
              _this.activeRides,
            ) &&
            const DeepCollectionEquality().equals(
              other.activeBids,
              _this.activeBids,
            ) &&
            const DeepCollectionEquality().equals(
              other.submittedOffers,
              _this.submittedOffers,
            ) &&
            (identical(other.isLoadingDispatch, _this.isLoadingDispatch) ||
                other.isLoadingDispatch == _this.isLoadingDispatch));
  }

  @override
  int get hashCode {
    final _this = this as DashboardState;
    return Object.hash(
      runtimeType,
      _this.isOnline,
      _this.isLoadingStats,
      _this.hasLoadedStats,
      _this.earnings,
      _this.completedTrips,
      _this.errorMessage,
      _this.statsErrorMessage,
      _this.vehicleType,
      const DeepCollectionEquality().hash(_this.activeRides),
      const DeepCollectionEquality().hash(_this.activeBids),
      const DeepCollectionEquality().hash(_this.submittedOffers),
      _this.isLoadingDispatch,
    );
  }

  @override
  String toString() {
    final _this = this as DashboardState;
    return 'DashboardState(isOnline: ${_this.isOnline}, isLoadingStats: ${_this.isLoadingStats}, hasLoadedStats: ${_this.hasLoadedStats}, earnings: ${_this.earnings}, completedTrips: ${_this.completedTrips}, errorMessage: ${_this.errorMessage}, statsErrorMessage: ${_this.statsErrorMessage}, vehicleType: ${_this.vehicleType}, activeRides: ${_this.activeRides}, activeBids: ${_this.activeBids}, submittedOffers: ${_this.submittedOffers}, isLoadingDispatch: ${_this.isLoadingDispatch})';
  }
}

/// @nodoc
abstract mixin class $DashboardStateCopyWith<$Res> {
  factory $DashboardStateCopyWith(
    DashboardState value,
    $Res Function(DashboardState) _then,
  ) = _$DashboardStateCopyWithImpl;
  @useResult
  $Res call({
    bool isOnline,
    bool isLoadingStats,
    bool hasLoadedStats,
    double earnings,
    int completedTrips,
    String? errorMessage,
    String? statsErrorMessage,
    String? vehicleType,
    List<RideSnapshot> activeRides,
    List<Map<String, dynamic>> activeBids,
    List<Map<String, dynamic>> submittedOffers,
    bool isLoadingDispatch,
  });
}

/// @nodoc
class _$DashboardStateCopyWithImpl<$Res>
    implements $DashboardStateCopyWith<$Res> {
  _$DashboardStateCopyWithImpl(this._self, this._then);

  final DashboardState _self;
  final $Res Function(DashboardState) _then;

  /// Create a copy of DashboardState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? isOnline = null,
    Object? isLoadingStats = null,
    Object? hasLoadedStats = null,
    Object? earnings = null,
    Object? completedTrips = null,
    Object? errorMessage = freezed,
    Object? statsErrorMessage = freezed,
    Object? vehicleType = freezed,
    Object? activeRides = null,
    Object? activeBids = null,
    Object? submittedOffers = null,
    Object? isLoadingDispatch = null,
  }) {
    return _then(
      DashboardState(
        isOnline: null == isOnline
            ? _self.isOnline
            : isOnline // ignore: cast_nullable_to_non_nullable
                  as bool,
        isLoadingStats: null == isLoadingStats
            ? _self.isLoadingStats
            : isLoadingStats // ignore: cast_nullable_to_non_nullable
                  as bool,
        hasLoadedStats: null == hasLoadedStats
            ? _self.hasLoadedStats
            : hasLoadedStats // ignore: cast_nullable_to_non_nullable
                  as bool,
        earnings: null == earnings
            ? _self.earnings
            : earnings // ignore: cast_nullable_to_non_nullable
                  as double,
        completedTrips: null == completedTrips
            ? _self.completedTrips
            : completedTrips // ignore: cast_nullable_to_non_nullable
                  as int,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        statsErrorMessage: freezed == statsErrorMessage
            ? _self.statsErrorMessage
            : statsErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        vehicleType: freezed == vehicleType
            ? _self.vehicleType
            : vehicleType // ignore: cast_nullable_to_non_nullable
                  as String?,
        activeRides: null == activeRides
            ? _self.activeRides
            : activeRides // ignore: cast_nullable_to_non_nullable
                  as List<RideSnapshot>,
        activeBids: null == activeBids
            ? _self.activeBids
            : activeBids // ignore: cast_nullable_to_non_nullable
                  as List<Map<String, dynamic>>,
        submittedOffers: null == submittedOffers
            ? _self.submittedOffers
            : submittedOffers // ignore: cast_nullable_to_non_nullable
                  as List<Map<String, dynamic>>,
        isLoadingDispatch: null == isLoadingDispatch
            ? _self.isLoadingDispatch
            : isLoadingDispatch // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

class _DashboardState extends DashboardState {
  const _DashboardState({
    this.isOnline = false,
    this.isLoadingStats = false,
    this.hasLoadedStats = false,
    this.earnings = 0.0,
    this.completedTrips = 0,
    this.errorMessage,
    this.statsErrorMessage,
    this.vehicleType,
    List<RideSnapshot> activeRides = const <RideSnapshot>[],
    List<Map<String, dynamic>> activeBids = const <Map<String, dynamic>>[],
    List<Map<String, dynamic>> submittedOffers = const <Map<String, dynamic>>[],
    this.isLoadingDispatch = false,
  }) : _activeRides = activeRides,
       _activeBids = activeBids,
       _submittedOffers = submittedOffers,
       super._();

  @override
  @JsonKey()
  final bool isOnline;
  @override
  @JsonKey()
  final bool isLoadingStats;
  @override
  @JsonKey()
  final bool hasLoadedStats;
  @override
  @JsonKey()
  final double earnings;
  @override
  @JsonKey()
  final int completedTrips;
  @override
  final String? errorMessage;
  @override
  final String? statsErrorMessage;
  @override
  final String? vehicleType;
  final List<RideSnapshot> _activeRides;
  @override
  @JsonKey()
  List<RideSnapshot> get activeRides {
    if (_activeRides is EqualUnmodifiableListView) return _activeRides;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_activeRides);
  }

  final List<Map<String, dynamic>> _activeBids;
  @override
  @JsonKey()
  List<Map<String, dynamic>> get activeBids {
    if (_activeBids is EqualUnmodifiableListView) return _activeBids;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_activeBids);
  }

  final List<Map<String, dynamic>> _submittedOffers;
  @override
  @JsonKey()
  List<Map<String, dynamic>> get submittedOffers {
    if (_submittedOffers is EqualUnmodifiableListView) return _submittedOffers;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_submittedOffers);
  }

  @override
  @JsonKey()
  final bool isLoadingDispatch;

  /// Create a copy of DashboardState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$DashboardStateCopyWith<_DashboardState> get copyWith =>
      __$DashboardStateCopyWithImpl<_DashboardState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _DashboardState &&
            (identical(other.isOnline, isOnline) ||
                other.isOnline == isOnline) &&
            (identical(other.isLoadingStats, isLoadingStats) ||
                other.isLoadingStats == isLoadingStats) &&
            (identical(other.hasLoadedStats, hasLoadedStats) ||
                other.hasLoadedStats == hasLoadedStats) &&
            (identical(other.earnings, earnings) ||
                other.earnings == earnings) &&
            (identical(other.completedTrips, completedTrips) ||
                other.completedTrips == completedTrips) &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage) &&
            (identical(other.statsErrorMessage, statsErrorMessage) ||
                other.statsErrorMessage == statsErrorMessage) &&
            (identical(other.vehicleType, vehicleType) ||
                other.vehicleType == vehicleType) &&
            const DeepCollectionEquality().equals(
              other.activeRides,
              _activeRides,
            ) &&
            const DeepCollectionEquality().equals(
              other.activeBids,
              _activeBids,
            ) &&
            const DeepCollectionEquality().equals(
              other.submittedOffers,
              _submittedOffers,
            ) &&
            (identical(other.isLoadingDispatch, isLoadingDispatch) ||
                other.isLoadingDispatch == isLoadingDispatch));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      isOnline,
      isLoadingStats,
      hasLoadedStats,
      earnings,
      completedTrips,
      errorMessage,
      statsErrorMessage,
      vehicleType,
      const DeepCollectionEquality().hash(_activeRides),
      const DeepCollectionEquality().hash(_activeBids),
      const DeepCollectionEquality().hash(_submittedOffers),
      isLoadingDispatch,
    );
  }

  @override
  String toString() {
    return 'DashboardState(isOnline: $isOnline, isLoadingStats: $isLoadingStats, hasLoadedStats: $hasLoadedStats, earnings: $earnings, completedTrips: $completedTrips, errorMessage: $errorMessage, statsErrorMessage: $statsErrorMessage, vehicleType: $vehicleType, activeRides: $activeRides, activeBids: $activeBids, submittedOffers: $submittedOffers, isLoadingDispatch: $isLoadingDispatch)';
  }
}

/// @nodoc
abstract mixin class _$DashboardStateCopyWith<$Res>
    implements $DashboardStateCopyWith<$Res> {
  factory _$DashboardStateCopyWith(
    _DashboardState value,
    $Res Function(_DashboardState) _then,
  ) = __$DashboardStateCopyWithImpl;
  @override
  @useResult
  $Res call({
    bool isOnline,
    bool isLoadingStats,
    bool hasLoadedStats,
    double earnings,
    int completedTrips,
    String? errorMessage,
    String? statsErrorMessage,
    String? vehicleType,
    List<RideSnapshot> activeRides,
    List<Map<String, dynamic>> activeBids,
    List<Map<String, dynamic>> submittedOffers,
    bool isLoadingDispatch,
  });
}

/// @nodoc
class __$DashboardStateCopyWithImpl<$Res>
    implements _$DashboardStateCopyWith<$Res> {
  __$DashboardStateCopyWithImpl(this._self, this._then);

  final _DashboardState _self;
  final $Res Function(_DashboardState) _then;

  /// Create a copy of DashboardState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? isOnline = null,
    Object? isLoadingStats = null,
    Object? hasLoadedStats = null,
    Object? earnings = null,
    Object? completedTrips = null,
    Object? errorMessage = freezed,
    Object? statsErrorMessage = freezed,
    Object? vehicleType = freezed,
    Object? activeRides = null,
    Object? activeBids = null,
    Object? submittedOffers = null,
    Object? isLoadingDispatch = null,
  }) {
    return _then(
      _DashboardState(
        isOnline: null == isOnline
            ? _self.isOnline
            : isOnline // ignore: cast_nullable_to_non_nullable
                  as bool,
        isLoadingStats: null == isLoadingStats
            ? _self.isLoadingStats
            : isLoadingStats // ignore: cast_nullable_to_non_nullable
                  as bool,
        hasLoadedStats: null == hasLoadedStats
            ? _self.hasLoadedStats
            : hasLoadedStats // ignore: cast_nullable_to_non_nullable
                  as bool,
        earnings: null == earnings
            ? _self.earnings
            : earnings // ignore: cast_nullable_to_non_nullable
                  as double,
        completedTrips: null == completedTrips
            ? _self.completedTrips
            : completedTrips // ignore: cast_nullable_to_non_nullable
                  as int,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        statsErrorMessage: freezed == statsErrorMessage
            ? _self.statsErrorMessage
            : statsErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        vehicleType: freezed == vehicleType
            ? _self.vehicleType
            : vehicleType // ignore: cast_nullable_to_non_nullable
                  as String?,
        activeRides: null == activeRides
            ? _self._activeRides
            : activeRides // ignore: cast_nullable_to_non_nullable
                  as List<RideSnapshot>,
        activeBids: null == activeBids
            ? _self._activeBids
            : activeBids // ignore: cast_nullable_to_non_nullable
                  as List<Map<String, dynamic>>,
        submittedOffers: null == submittedOffers
            ? _self._submittedOffers
            : submittedOffers // ignore: cast_nullable_to_non_nullable
                  as List<Map<String, dynamic>>,
        isLoadingDispatch: null == isLoadingDispatch
            ? _self.isLoadingDispatch
            : isLoadingDispatch // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}
