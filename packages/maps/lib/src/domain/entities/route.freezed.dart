// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'route.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Route {
  @JsonKey(name: 'polylinePoints', readValue: _readPoints, fromJson: _points)
  List<List<double>> get polylinePoints;
  @JsonKey(
    name: 'distanceKm',
    readValue: _readDistanceKm,
    fromJson: SafeParse.toDouble,
  )
  double get distanceKm;
  @JsonKey(name: 'durationSeconds', readValue: _readDurationSeconds)
  int get durationSeconds;
  @JsonKey(fromJson: _readString)
  String get summary;
  @JsonKey(fromJson: _readPreference)
  String get preference;
  @JsonKey(fromJson: _readProfile)
  String get profile;

  /// Create a copy of Route
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RouteCopyWith<Route> get copyWith =>
      _$RouteCopyWithImpl<Route>(this as Route, _$identity);

  /// Serializes this Route to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as Route;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is Route &&
            const DeepCollectionEquality().equals(
              other.polylinePoints,
              _this.polylinePoints,
            ) &&
            (identical(other.distanceKm, _this.distanceKm) ||
                other.distanceKm == _this.distanceKm) &&
            (identical(other.durationSeconds, _this.durationSeconds) ||
                other.durationSeconds == _this.durationSeconds) &&
            (identical(other.summary, _this.summary) ||
                other.summary == _this.summary) &&
            (identical(other.preference, _this.preference) ||
                other.preference == _this.preference) &&
            (identical(other.profile, _this.profile) ||
                other.profile == _this.profile));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as Route;
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_this.polylinePoints),
      _this.distanceKm,
      _this.durationSeconds,
      _this.summary,
      _this.preference,
      _this.profile,
    );
  }

  @override
  String toString() {
    final _this = this as Route;
    return 'Route(polylinePoints: ${_this.polylinePoints}, distanceKm: ${_this.distanceKm}, durationSeconds: ${_this.durationSeconds}, summary: ${_this.summary}, preference: ${_this.preference}, profile: ${_this.profile})';
  }
}

/// @nodoc
abstract mixin class $RouteCopyWith<$Res> {
  factory $RouteCopyWith(Route value, $Res Function(Route) _then) =
      _$RouteCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(name: 'polylinePoints', readValue: _readPoints, fromJson: _points)
    List<List<double>> polylinePoints,
    @JsonKey(
      name: 'distanceKm',
      readValue: _readDistanceKm,
      fromJson: SafeParse.toDouble,
    )
    double distanceKm,
    @JsonKey(name: 'durationSeconds', readValue: _readDurationSeconds)
    int durationSeconds,
    @JsonKey(fromJson: _readString) String summary,
    @JsonKey(fromJson: _readPreference) String preference,
    @JsonKey(fromJson: _readProfile) String profile,
  });
}

/// @nodoc
class _$RouteCopyWithImpl<$Res> implements $RouteCopyWith<$Res> {
  _$RouteCopyWithImpl(this._self, this._then);

  final Route _self;
  final $Res Function(Route) _then;

  /// Create a copy of Route
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? polylinePoints = null,
    Object? distanceKm = null,
    Object? durationSeconds = null,
    Object? summary = null,
    Object? preference = null,
    Object? profile = null,
  }) {
    return _then(
      Route(
        polylinePoints: null == polylinePoints
            ? _self.polylinePoints
            : polylinePoints // ignore: cast_nullable_to_non_nullable
                  as List<List<double>>,
        distanceKm: null == distanceKm
            ? _self.distanceKm
            : distanceKm // ignore: cast_nullable_to_non_nullable
                  as double,
        durationSeconds: null == durationSeconds
            ? _self.durationSeconds
            : durationSeconds // ignore: cast_nullable_to_non_nullable
                  as int,
        summary: null == summary
            ? _self.summary
            : summary // ignore: cast_nullable_to_non_nullable
                  as String,
        preference: null == preference
            ? _self.preference
            : preference // ignore: cast_nullable_to_non_nullable
                  as String,
        profile: null == profile
            ? _self.profile
            : profile // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(createToJson: true)
class _Route extends Route {
  const _Route({
    @JsonKey(name: 'polylinePoints', readValue: _readPoints, fromJson: _points)
    required List<List<double>> polylinePoints,
    @JsonKey(
      name: 'distanceKm',
      readValue: _readDistanceKm,
      fromJson: SafeParse.toDouble,
    )
    required this.distanceKm,
    @JsonKey(name: 'durationSeconds', readValue: _readDurationSeconds)
    required this.durationSeconds,
    @JsonKey(fromJson: _readString) this.summary = '',
    @JsonKey(fromJson: _readPreference) this.preference = 'fastest',
    @JsonKey(fromJson: _readProfile) this.profile = 'driving',
  }) : _polylinePoints = polylinePoints,
       super._();
  factory _Route.fromJson(Map<String, dynamic> json) => _$RouteFromJson(json);

  final List<List<double>> _polylinePoints;
  @override
  @JsonKey(name: 'polylinePoints', readValue: _readPoints, fromJson: _points)
  List<List<double>> get polylinePoints {
    if (_polylinePoints is EqualUnmodifiableListView) return _polylinePoints;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_polylinePoints);
  }

  @override
  @JsonKey(
    name: 'distanceKm',
    readValue: _readDistanceKm,
    fromJson: SafeParse.toDouble,
  )
  final double distanceKm;
  @override
  @JsonKey(name: 'durationSeconds', readValue: _readDurationSeconds)
  final int durationSeconds;
  @override
  @JsonKey(fromJson: _readString)
  final String summary;
  @override
  @JsonKey(fromJson: _readPreference)
  final String preference;
  @override
  @JsonKey(fromJson: _readProfile)
  final String profile;

  /// Create a copy of Route
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RouteCopyWith<_Route> get copyWith =>
      __$RouteCopyWithImpl<_Route>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$RouteToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _Route &&
            const DeepCollectionEquality().equals(
              other.polylinePoints,
              _polylinePoints,
            ) &&
            (identical(other.distanceKm, distanceKm) ||
                other.distanceKm == distanceKm) &&
            (identical(other.durationSeconds, durationSeconds) ||
                other.durationSeconds == durationSeconds) &&
            (identical(other.summary, summary) || other.summary == summary) &&
            (identical(other.preference, preference) ||
                other.preference == preference) &&
            (identical(other.profile, profile) || other.profile == profile));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_polylinePoints),
      distanceKm,
      durationSeconds,
      summary,
      preference,
      profile,
    );
  }

  @override
  String toString() {
    return 'Route(polylinePoints: $polylinePoints, distanceKm: $distanceKm, durationSeconds: $durationSeconds, summary: $summary, preference: $preference, profile: $profile)';
  }
}

/// @nodoc
abstract mixin class _$RouteCopyWith<$Res> implements $RouteCopyWith<$Res> {
  factory _$RouteCopyWith(_Route value, $Res Function(_Route) _then) =
      __$RouteCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(name: 'polylinePoints', readValue: _readPoints, fromJson: _points)
    List<List<double>> polylinePoints,
    @JsonKey(
      name: 'distanceKm',
      readValue: _readDistanceKm,
      fromJson: SafeParse.toDouble,
    )
    double distanceKm,
    @JsonKey(name: 'durationSeconds', readValue: _readDurationSeconds)
    int durationSeconds,
    @JsonKey(fromJson: _readString) String summary,
    @JsonKey(fromJson: _readPreference) String preference,
    @JsonKey(fromJson: _readProfile) String profile,
  });
}

/// @nodoc
class __$RouteCopyWithImpl<$Res> implements _$RouteCopyWith<$Res> {
  __$RouteCopyWithImpl(this._self, this._then);

  final _Route _self;
  final $Res Function(_Route) _then;

  /// Create a copy of Route
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? polylinePoints = null,
    Object? distanceKm = null,
    Object? durationSeconds = null,
    Object? summary = null,
    Object? preference = null,
    Object? profile = null,
  }) {
    return _then(
      _Route(
        polylinePoints: null == polylinePoints
            ? _self._polylinePoints
            : polylinePoints // ignore: cast_nullable_to_non_nullable
                  as List<List<double>>,
        distanceKm: null == distanceKm
            ? _self.distanceKm
            : distanceKm // ignore: cast_nullable_to_non_nullable
                  as double,
        durationSeconds: null == durationSeconds
            ? _self.durationSeconds
            : durationSeconds // ignore: cast_nullable_to_non_nullable
                  as int,
        summary: null == summary
            ? _self.summary
            : summary // ignore: cast_nullable_to_non_nullable
                  as String,
        preference: null == preference
            ? _self.preference
            : preference // ignore: cast_nullable_to_non_nullable
                  as String,
        profile: null == profile
            ? _self.profile
            : profile // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}
