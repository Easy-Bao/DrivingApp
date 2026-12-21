// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'place.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Place {
  @JsonKey(fromJson: _stringOrEmpty)
  String get id;
  @JsonKey(fromJson: _stringOrEmpty)
  String get name;
  @JsonKey(
    name: 'fullAddress',
    readValue: _readFullAddress,
    fromJson: _stringOrEmpty,
  )
  String get fullAddress;
  @JsonKey(readValue: _readLatitude, fromJson: _latitude)
  double get latitude;
  @JsonKey(readValue: _readLongitude, fromJson: _longitude)
  double get longitude;
  @JsonKey(fromJson: _stringOrNull)
  String? get category;
  @JsonKey(
    name: 'distanceKm',
    readValue: _readDistanceKm,
    fromJson: _distanceKm,
  )
  double? get distanceKm;
  @JsonKey(
    name: 'matchType',
    readValue: _readMatchType,
    fromJson: _stringOrNull,
  )
  String? get matchType;
  @JsonKey(
    name: 'distanceMeters',
    readValue: _readDistanceMeters,
    fromJson: _distanceMeters,
  )
  double? get distanceMeters;
  @JsonKey(fromJson: _confidence)
  double? get confidence;
  @JsonKey(fromJson: _contextMap)
  Map<String, String> get context;

  /// Create a copy of Place
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $PlaceCopyWith<Place> get copyWith =>
      _$PlaceCopyWithImpl<Place>(this as Place, _$identity);

  /// Serializes this Place to a JSON map.
  Map<String, dynamic> toJson();

  @override
  bool operator ==(Object other) {
    final _this = this as Place;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is Place &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.name, _this.name) || other.name == _this.name) &&
            (identical(other.fullAddress, _this.fullAddress) ||
                other.fullAddress == _this.fullAddress) &&
            (identical(other.latitude, _this.latitude) ||
                other.latitude == _this.latitude) &&
            (identical(other.longitude, _this.longitude) ||
                other.longitude == _this.longitude) &&
            (identical(other.category, _this.category) ||
                other.category == _this.category) &&
            (identical(other.distanceKm, _this.distanceKm) ||
                other.distanceKm == _this.distanceKm) &&
            (identical(other.matchType, _this.matchType) ||
                other.matchType == _this.matchType) &&
            (identical(other.distanceMeters, _this.distanceMeters) ||
                other.distanceMeters == _this.distanceMeters) &&
            (identical(other.confidence, _this.confidence) ||
                other.confidence == _this.confidence) &&
            const DeepCollectionEquality().equals(
              other.context,
              _this.context,
            ));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as Place;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.name,
      _this.fullAddress,
      _this.latitude,
      _this.longitude,
      _this.category,
      _this.distanceKm,
      _this.matchType,
      _this.distanceMeters,
      _this.confidence,
      const DeepCollectionEquality().hash(_this.context),
    );
  }

  @override
  String toString() {
    final _this = this as Place;
    return 'Place(id: ${_this.id}, name: ${_this.name}, fullAddress: ${_this.fullAddress}, latitude: ${_this.latitude}, longitude: ${_this.longitude}, category: ${_this.category}, distanceKm: ${_this.distanceKm}, matchType: ${_this.matchType}, distanceMeters: ${_this.distanceMeters}, confidence: ${_this.confidence}, context: ${_this.context})';
  }
}

/// @nodoc
abstract mixin class $PlaceCopyWith<$Res> {
  factory $PlaceCopyWith(Place value, $Res Function(Place) _then) =
      _$PlaceCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(fromJson: _stringOrEmpty) String id,
    @JsonKey(fromJson: _stringOrEmpty) String name,
    @JsonKey(
      name: 'fullAddress',
      readValue: _readFullAddress,
      fromJson: _stringOrEmpty,
    )
    String fullAddress,
    @JsonKey(readValue: _readLatitude, fromJson: _latitude) double latitude,
    @JsonKey(readValue: _readLongitude, fromJson: _longitude) double longitude,
    @JsonKey(fromJson: _stringOrNull) String? category,
    @JsonKey(
      name: 'distanceKm',
      readValue: _readDistanceKm,
      fromJson: _distanceKm,
    )
    double? distanceKm,
    @JsonKey(
      name: 'matchType',
      readValue: _readMatchType,
      fromJson: _stringOrNull,
    )
    String? matchType,
    @JsonKey(
      name: 'distanceMeters',
      readValue: _readDistanceMeters,
      fromJson: _distanceMeters,
    )
    double? distanceMeters,
    @JsonKey(fromJson: _confidence) double? confidence,
    @JsonKey(fromJson: _contextMap) Map<String, String> context,
  });
}

/// @nodoc
class _$PlaceCopyWithImpl<$Res> implements $PlaceCopyWith<$Res> {
  _$PlaceCopyWithImpl(this._self, this._then);

  final Place _self;
  final $Res Function(Place) _then;

  /// Create a copy of Place
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? fullAddress = null,
    Object? latitude = null,
    Object? longitude = null,
    Object? category = freezed,
    Object? distanceKm = freezed,
    Object? matchType = freezed,
    Object? distanceMeters = freezed,
    Object? confidence = freezed,
    Object? context = null,
  }) {
    return _then(
      Place(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        fullAddress: null == fullAddress
            ? _self.fullAddress
            : fullAddress // ignore: cast_nullable_to_non_nullable
                  as String,
        latitude: null == latitude
            ? _self.latitude
            : latitude // ignore: cast_nullable_to_non_nullable
                  as double,
        longitude: null == longitude
            ? _self.longitude
            : longitude // ignore: cast_nullable_to_non_nullable
                  as double,
        category: freezed == category
            ? _self.category
            : category // ignore: cast_nullable_to_non_nullable
                  as String?,
        distanceKm: freezed == distanceKm
            ? _self.distanceKm
            : distanceKm // ignore: cast_nullable_to_non_nullable
                  as double?,
        matchType: freezed == matchType
            ? _self.matchType
            : matchType // ignore: cast_nullable_to_non_nullable
                  as String?,
        distanceMeters: freezed == distanceMeters
            ? _self.distanceMeters
            : distanceMeters // ignore: cast_nullable_to_non_nullable
                  as double?,
        confidence: freezed == confidence
            ? _self.confidence
            : confidence // ignore: cast_nullable_to_non_nullable
                  as double?,
        context: null == context
            ? _self.context
            : context // ignore: cast_nullable_to_non_nullable
                  as Map<String, String>,
      ),
    );
  }
}

/// @nodoc

@JsonSerializable(createToJson: true)
class _Place extends Place {
  const _Place({
    @JsonKey(fromJson: _stringOrEmpty) required this.id,
    @JsonKey(fromJson: _stringOrEmpty) required this.name,
    @JsonKey(
      name: 'fullAddress',
      readValue: _readFullAddress,
      fromJson: _stringOrEmpty,
    )
    required this.fullAddress,
    @JsonKey(readValue: _readLatitude, fromJson: _latitude)
    required this.latitude,
    @JsonKey(readValue: _readLongitude, fromJson: _longitude)
    required this.longitude,
    @JsonKey(fromJson: _stringOrNull) this.category,
    @JsonKey(
      name: 'distanceKm',
      readValue: _readDistanceKm,
      fromJson: _distanceKm,
    )
    this.distanceKm,
    @JsonKey(
      name: 'matchType',
      readValue: _readMatchType,
      fromJson: _stringOrNull,
    )
    this.matchType,
    @JsonKey(
      name: 'distanceMeters',
      readValue: _readDistanceMeters,
      fromJson: _distanceMeters,
    )
    this.distanceMeters,
    @JsonKey(fromJson: _confidence) this.confidence,
    @JsonKey(fromJson: _contextMap) Map<String, String> context = const {},
  }) : _context = context,
       super._();
  factory _Place.fromJson(Map<String, dynamic> json) => _$PlaceFromJson(json);

  @override
  @JsonKey(fromJson: _stringOrEmpty)
  final String id;
  @override
  @JsonKey(fromJson: _stringOrEmpty)
  final String name;
  @override
  @JsonKey(
    name: 'fullAddress',
    readValue: _readFullAddress,
    fromJson: _stringOrEmpty,
  )
  final String fullAddress;
  @override
  @JsonKey(readValue: _readLatitude, fromJson: _latitude)
  final double latitude;
  @override
  @JsonKey(readValue: _readLongitude, fromJson: _longitude)
  final double longitude;
  @override
  @JsonKey(fromJson: _stringOrNull)
  final String? category;
  @override
  @JsonKey(
    name: 'distanceKm',
    readValue: _readDistanceKm,
    fromJson: _distanceKm,
  )
  final double? distanceKm;
  @override
  @JsonKey(
    name: 'matchType',
    readValue: _readMatchType,
    fromJson: _stringOrNull,
  )
  final String? matchType;
  @override
  @JsonKey(
    name: 'distanceMeters',
    readValue: _readDistanceMeters,
    fromJson: _distanceMeters,
  )
  final double? distanceMeters;
  @override
  @JsonKey(fromJson: _confidence)
  final double? confidence;
  final Map<String, String> _context;
  @override
  @JsonKey(fromJson: _contextMap)
  Map<String, String> get context {
    if (_context is EqualUnmodifiableMapView) return _context;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_context);
  }

  /// Create a copy of Place
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$PlaceCopyWith<_Place> get copyWith =>
      __$PlaceCopyWithImpl<_Place>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$PlaceToJson(this);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _Place &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.fullAddress, fullAddress) ||
                other.fullAddress == fullAddress) &&
            (identical(other.latitude, latitude) ||
                other.latitude == latitude) &&
            (identical(other.longitude, longitude) ||
                other.longitude == longitude) &&
            (identical(other.category, category) ||
                other.category == category) &&
            (identical(other.distanceKm, distanceKm) ||
                other.distanceKm == distanceKm) &&
            (identical(other.matchType, matchType) ||
                other.matchType == matchType) &&
            (identical(other.distanceMeters, distanceMeters) ||
                other.distanceMeters == distanceMeters) &&
            (identical(other.confidence, confidence) ||
                other.confidence == confidence) &&
            const DeepCollectionEquality().equals(other.context, _context));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      id,
      name,
      fullAddress,
      latitude,
      longitude,
      category,
      distanceKm,
      matchType,
      distanceMeters,
      confidence,
      const DeepCollectionEquality().hash(_context),
    );
  }

  @override
  String toString() {
    return 'Place(id: $id, name: $name, fullAddress: $fullAddress, latitude: $latitude, longitude: $longitude, category: $category, distanceKm: $distanceKm, matchType: $matchType, distanceMeters: $distanceMeters, confidence: $confidence, context: $context)';
  }
}

/// @nodoc
abstract mixin class _$PlaceCopyWith<$Res> implements $PlaceCopyWith<$Res> {
  factory _$PlaceCopyWith(_Place value, $Res Function(_Place) _then) =
      __$PlaceCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(fromJson: _stringOrEmpty) String id,
    @JsonKey(fromJson: _stringOrEmpty) String name,
    @JsonKey(
      name: 'fullAddress',
      readValue: _readFullAddress,
      fromJson: _stringOrEmpty,
    )
    String fullAddress,
    @JsonKey(readValue: _readLatitude, fromJson: _latitude) double latitude,
    @JsonKey(readValue: _readLongitude, fromJson: _longitude) double longitude,
    @JsonKey(fromJson: _stringOrNull) String? category,
    @JsonKey(
      name: 'distanceKm',
      readValue: _readDistanceKm,
      fromJson: _distanceKm,
    )
    double? distanceKm,
    @JsonKey(
      name: 'matchType',
      readValue: _readMatchType,
      fromJson: _stringOrNull,
    )
    String? matchType,
    @JsonKey(
      name: 'distanceMeters',
      readValue: _readDistanceMeters,
      fromJson: _distanceMeters,
    )
    double? distanceMeters,
    @JsonKey(fromJson: _confidence) double? confidence,
    @JsonKey(fromJson: _contextMap) Map<String, String> context,
  });
}

/// @nodoc
class __$PlaceCopyWithImpl<$Res> implements _$PlaceCopyWith<$Res> {
  __$PlaceCopyWithImpl(this._self, this._then);

  final _Place _self;
  final $Res Function(_Place) _then;

  /// Create a copy of Place
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? fullAddress = null,
    Object? latitude = null,
    Object? longitude = null,
    Object? category = freezed,
    Object? distanceKm = freezed,
    Object? matchType = freezed,
    Object? distanceMeters = freezed,
    Object? confidence = freezed,
    Object? context = null,
  }) {
    return _then(
      _Place(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        fullAddress: null == fullAddress
            ? _self.fullAddress
            : fullAddress // ignore: cast_nullable_to_non_nullable
                  as String,
        latitude: null == latitude
            ? _self.latitude
            : latitude // ignore: cast_nullable_to_non_nullable
                  as double,
        longitude: null == longitude
            ? _self.longitude
            : longitude // ignore: cast_nullable_to_non_nullable
                  as double,
        category: freezed == category
            ? _self.category
            : category // ignore: cast_nullable_to_non_nullable
                  as String?,
        distanceKm: freezed == distanceKm
            ? _self.distanceKm
            : distanceKm // ignore: cast_nullable_to_non_nullable
                  as double?,
        matchType: freezed == matchType
            ? _self.matchType
            : matchType // ignore: cast_nullable_to_non_nullable
                  as String?,
        distanceMeters: freezed == distanceMeters
            ? _self.distanceMeters
            : distanceMeters // ignore: cast_nullable_to_non_nullable
                  as double?,
        confidence: freezed == confidence
            ? _self.confidence
            : confidence // ignore: cast_nullable_to_non_nullable
                  as double?,
        context: null == context
            ? _self._context
            : context // ignore: cast_nullable_to_non_nullable
                  as Map<String, String>,
      ),
    );
  }
}
