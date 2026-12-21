// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'search_destination_cubit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SearchDestinationState {
  List<Place> get results;
  List<Place> get allNearbyPlaces;
  int get displayedCount;
  int get currentNearbyPage;
  bool get isLoadingMoreNearby;
  bool get hasMoreNearbyPages;
  bool get isSearching;
  bool get isLoadingNearby;
  Map<String, double> get drivingDistances;
  Set<String> get drivingDistanceRequests;
  double? get userLatitude;
  double? get userLongitude;
  String? get nearbyError;
  String? get searchError;

  /// Create a copy of SearchDestinationState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SearchDestinationStateCopyWith<SearchDestinationState> get copyWith =>
      _$SearchDestinationStateCopyWithImpl<SearchDestinationState>(
        this as SearchDestinationState,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as SearchDestinationState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SearchDestinationState &&
            const DeepCollectionEquality().equals(
              other.results,
              _this.results,
            ) &&
            const DeepCollectionEquality().equals(
              other.allNearbyPlaces,
              _this.allNearbyPlaces,
            ) &&
            (identical(other.displayedCount, _this.displayedCount) ||
                other.displayedCount == _this.displayedCount) &&
            (identical(other.currentNearbyPage, _this.currentNearbyPage) ||
                other.currentNearbyPage == _this.currentNearbyPage) &&
            (identical(other.isLoadingMoreNearby, _this.isLoadingMoreNearby) ||
                other.isLoadingMoreNearby == _this.isLoadingMoreNearby) &&
            (identical(other.hasMoreNearbyPages, _this.hasMoreNearbyPages) ||
                other.hasMoreNearbyPages == _this.hasMoreNearbyPages) &&
            (identical(other.isSearching, _this.isSearching) ||
                other.isSearching == _this.isSearching) &&
            (identical(other.isLoadingNearby, _this.isLoadingNearby) ||
                other.isLoadingNearby == _this.isLoadingNearby) &&
            const DeepCollectionEquality().equals(
              other.drivingDistances,
              _this.drivingDistances,
            ) &&
            const DeepCollectionEquality().equals(
              other.drivingDistanceRequests,
              _this.drivingDistanceRequests,
            ) &&
            (identical(other.userLatitude, _this.userLatitude) ||
                other.userLatitude == _this.userLatitude) &&
            (identical(other.userLongitude, _this.userLongitude) ||
                other.userLongitude == _this.userLongitude) &&
            (identical(other.nearbyError, _this.nearbyError) ||
                other.nearbyError == _this.nearbyError) &&
            (identical(other.searchError, _this.searchError) ||
                other.searchError == _this.searchError));
  }

  @override
  int get hashCode {
    final _this = this as SearchDestinationState;
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_this.results),
      const DeepCollectionEquality().hash(_this.allNearbyPlaces),
      _this.displayedCount,
      _this.currentNearbyPage,
      _this.isLoadingMoreNearby,
      _this.hasMoreNearbyPages,
      _this.isSearching,
      _this.isLoadingNearby,
      const DeepCollectionEquality().hash(_this.drivingDistances),
      const DeepCollectionEquality().hash(_this.drivingDistanceRequests),
      _this.userLatitude,
      _this.userLongitude,
      _this.nearbyError,
      _this.searchError,
    );
  }

  @override
  String toString() {
    final _this = this as SearchDestinationState;
    return 'SearchDestinationState(results: ${_this.results}, allNearbyPlaces: ${_this.allNearbyPlaces}, displayedCount: ${_this.displayedCount}, currentNearbyPage: ${_this.currentNearbyPage}, isLoadingMoreNearby: ${_this.isLoadingMoreNearby}, hasMoreNearbyPages: ${_this.hasMoreNearbyPages}, isSearching: ${_this.isSearching}, isLoadingNearby: ${_this.isLoadingNearby}, drivingDistances: ${_this.drivingDistances}, drivingDistanceRequests: ${_this.drivingDistanceRequests}, userLatitude: ${_this.userLatitude}, userLongitude: ${_this.userLongitude}, nearbyError: ${_this.nearbyError}, searchError: ${_this.searchError})';
  }
}

/// @nodoc
abstract mixin class $SearchDestinationStateCopyWith<$Res> {
  factory $SearchDestinationStateCopyWith(
    SearchDestinationState value,
    $Res Function(SearchDestinationState) _then,
  ) = _$SearchDestinationStateCopyWithImpl;
  @useResult
  $Res call({
    List<Place> results,
    List<Place> allNearbyPlaces,
    int displayedCount,
    int currentNearbyPage,
    bool isLoadingMoreNearby,
    bool hasMoreNearbyPages,
    bool isSearching,
    bool isLoadingNearby,
    Map<String, double> drivingDistances,
    Set<String> drivingDistanceRequests,
    double? userLatitude,
    double? userLongitude,
    String? nearbyError,
    String? searchError,
  });
}

/// @nodoc
class _$SearchDestinationStateCopyWithImpl<$Res>
    implements $SearchDestinationStateCopyWith<$Res> {
  _$SearchDestinationStateCopyWithImpl(this._self, this._then);

  final SearchDestinationState _self;
  final $Res Function(SearchDestinationState) _then;

  /// Create a copy of SearchDestinationState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? results = null,
    Object? allNearbyPlaces = null,
    Object? displayedCount = null,
    Object? currentNearbyPage = null,
    Object? isLoadingMoreNearby = null,
    Object? hasMoreNearbyPages = null,
    Object? isSearching = null,
    Object? isLoadingNearby = null,
    Object? drivingDistances = null,
    Object? drivingDistanceRequests = null,
    Object? userLatitude = freezed,
    Object? userLongitude = freezed,
    Object? nearbyError = freezed,
    Object? searchError = freezed,
  }) {
    return _then(
      SearchDestinationState(
        results: null == results
            ? _self.results
            : results // ignore: cast_nullable_to_non_nullable
                  as List<Place>,
        allNearbyPlaces: null == allNearbyPlaces
            ? _self.allNearbyPlaces
            : allNearbyPlaces // ignore: cast_nullable_to_non_nullable
                  as List<Place>,
        displayedCount: null == displayedCount
            ? _self.displayedCount
            : displayedCount // ignore: cast_nullable_to_non_nullable
                  as int,
        currentNearbyPage: null == currentNearbyPage
            ? _self.currentNearbyPage
            : currentNearbyPage // ignore: cast_nullable_to_non_nullable
                  as int,
        isLoadingMoreNearby: null == isLoadingMoreNearby
            ? _self.isLoadingMoreNearby
            : isLoadingMoreNearby // ignore: cast_nullable_to_non_nullable
                  as bool,
        hasMoreNearbyPages: null == hasMoreNearbyPages
            ? _self.hasMoreNearbyPages
            : hasMoreNearbyPages // ignore: cast_nullable_to_non_nullable
                  as bool,
        isSearching: null == isSearching
            ? _self.isSearching
            : isSearching // ignore: cast_nullable_to_non_nullable
                  as bool,
        isLoadingNearby: null == isLoadingNearby
            ? _self.isLoadingNearby
            : isLoadingNearby // ignore: cast_nullable_to_non_nullable
                  as bool,
        drivingDistances: null == drivingDistances
            ? _self.drivingDistances
            : drivingDistances // ignore: cast_nullable_to_non_nullable
                  as Map<String, double>,
        drivingDistanceRequests: null == drivingDistanceRequests
            ? _self.drivingDistanceRequests
            : drivingDistanceRequests // ignore: cast_nullable_to_non_nullable
                  as Set<String>,
        userLatitude: freezed == userLatitude
            ? _self.userLatitude
            : userLatitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        userLongitude: freezed == userLongitude
            ? _self.userLongitude
            : userLongitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        nearbyError: freezed == nearbyError
            ? _self.nearbyError
            : nearbyError // ignore: cast_nullable_to_non_nullable
                  as String?,
        searchError: freezed == searchError
            ? _self.searchError
            : searchError // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _SearchDestinationState extends SearchDestinationState {
  const _SearchDestinationState({
    List<Place> results = const <Place>[],
    List<Place> allNearbyPlaces = const <Place>[],
    this.displayedCount = 10,
    this.currentNearbyPage = 1,
    this.isLoadingMoreNearby = false,
    this.hasMoreNearbyPages = true,
    this.isSearching = false,
    this.isLoadingNearby = false,
    Map<String, double> drivingDistances = const <String, double>{},
    Set<String> drivingDistanceRequests = const <String>{},
    this.userLatitude,
    this.userLongitude,
    this.nearbyError,
    this.searchError,
  }) : _results = results,
       _allNearbyPlaces = allNearbyPlaces,
       _drivingDistances = drivingDistances,
       _drivingDistanceRequests = drivingDistanceRequests,
       super._();

  final List<Place> _results;
  @override
  @JsonKey()
  List<Place> get results {
    if (_results is EqualUnmodifiableListView) return _results;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_results);
  }

  final List<Place> _allNearbyPlaces;
  @override
  @JsonKey()
  List<Place> get allNearbyPlaces {
    if (_allNearbyPlaces is EqualUnmodifiableListView) return _allNearbyPlaces;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_allNearbyPlaces);
  }

  @override
  @JsonKey()
  final int displayedCount;
  @override
  @JsonKey()
  final int currentNearbyPage;
  @override
  @JsonKey()
  final bool isLoadingMoreNearby;
  @override
  @JsonKey()
  final bool hasMoreNearbyPages;
  @override
  @JsonKey()
  final bool isSearching;
  @override
  @JsonKey()
  final bool isLoadingNearby;
  final Map<String, double> _drivingDistances;
  @override
  @JsonKey()
  Map<String, double> get drivingDistances {
    if (_drivingDistances is EqualUnmodifiableMapView) return _drivingDistances;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_drivingDistances);
  }

  final Set<String> _drivingDistanceRequests;
  @override
  @JsonKey()
  Set<String> get drivingDistanceRequests {
    if (_drivingDistanceRequests is EqualUnmodifiableSetView)
      return _drivingDistanceRequests;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableSetView(_drivingDistanceRequests);
  }

  @override
  final double? userLatitude;
  @override
  final double? userLongitude;
  @override
  final String? nearbyError;
  @override
  final String? searchError;

  /// Create a copy of SearchDestinationState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$SearchDestinationStateCopyWith<_SearchDestinationState> get copyWith =>
      __$SearchDestinationStateCopyWithImpl<_SearchDestinationState>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _SearchDestinationState &&
            const DeepCollectionEquality().equals(other.results, _results) &&
            const DeepCollectionEquality().equals(
              other.allNearbyPlaces,
              _allNearbyPlaces,
            ) &&
            (identical(other.displayedCount, displayedCount) ||
                other.displayedCount == displayedCount) &&
            (identical(other.currentNearbyPage, currentNearbyPage) ||
                other.currentNearbyPage == currentNearbyPage) &&
            (identical(other.isLoadingMoreNearby, isLoadingMoreNearby) ||
                other.isLoadingMoreNearby == isLoadingMoreNearby) &&
            (identical(other.hasMoreNearbyPages, hasMoreNearbyPages) ||
                other.hasMoreNearbyPages == hasMoreNearbyPages) &&
            (identical(other.isSearching, isSearching) ||
                other.isSearching == isSearching) &&
            (identical(other.isLoadingNearby, isLoadingNearby) ||
                other.isLoadingNearby == isLoadingNearby) &&
            const DeepCollectionEquality().equals(
              other.drivingDistances,
              _drivingDistances,
            ) &&
            const DeepCollectionEquality().equals(
              other.drivingDistanceRequests,
              _drivingDistanceRequests,
            ) &&
            (identical(other.userLatitude, userLatitude) ||
                other.userLatitude == userLatitude) &&
            (identical(other.userLongitude, userLongitude) ||
                other.userLongitude == userLongitude) &&
            (identical(other.nearbyError, nearbyError) ||
                other.nearbyError == nearbyError) &&
            (identical(other.searchError, searchError) ||
                other.searchError == searchError));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_results),
      const DeepCollectionEquality().hash(_allNearbyPlaces),
      displayedCount,
      currentNearbyPage,
      isLoadingMoreNearby,
      hasMoreNearbyPages,
      isSearching,
      isLoadingNearby,
      const DeepCollectionEquality().hash(_drivingDistances),
      const DeepCollectionEquality().hash(_drivingDistanceRequests),
      userLatitude,
      userLongitude,
      nearbyError,
      searchError,
    );
  }

  @override
  String toString() {
    return 'SearchDestinationState(results: $results, allNearbyPlaces: $allNearbyPlaces, displayedCount: $displayedCount, currentNearbyPage: $currentNearbyPage, isLoadingMoreNearby: $isLoadingMoreNearby, hasMoreNearbyPages: $hasMoreNearbyPages, isSearching: $isSearching, isLoadingNearby: $isLoadingNearby, drivingDistances: $drivingDistances, drivingDistanceRequests: $drivingDistanceRequests, userLatitude: $userLatitude, userLongitude: $userLongitude, nearbyError: $nearbyError, searchError: $searchError)';
  }
}

/// @nodoc
abstract mixin class _$SearchDestinationStateCopyWith<$Res>
    implements $SearchDestinationStateCopyWith<$Res> {
  factory _$SearchDestinationStateCopyWith(
    _SearchDestinationState value,
    $Res Function(_SearchDestinationState) _then,
  ) = __$SearchDestinationStateCopyWithImpl;
  @override
  @useResult
  $Res call({
    List<Place> results,
    List<Place> allNearbyPlaces,
    int displayedCount,
    int currentNearbyPage,
    bool isLoadingMoreNearby,
    bool hasMoreNearbyPages,
    bool isSearching,
    bool isLoadingNearby,
    Map<String, double> drivingDistances,
    Set<String> drivingDistanceRequests,
    double? userLatitude,
    double? userLongitude,
    String? nearbyError,
    String? searchError,
  });
}

/// @nodoc
class __$SearchDestinationStateCopyWithImpl<$Res>
    implements _$SearchDestinationStateCopyWith<$Res> {
  __$SearchDestinationStateCopyWithImpl(this._self, this._then);

  final _SearchDestinationState _self;
  final $Res Function(_SearchDestinationState) _then;

  /// Create a copy of SearchDestinationState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? results = null,
    Object? allNearbyPlaces = null,
    Object? displayedCount = null,
    Object? currentNearbyPage = null,
    Object? isLoadingMoreNearby = null,
    Object? hasMoreNearbyPages = null,
    Object? isSearching = null,
    Object? isLoadingNearby = null,
    Object? drivingDistances = null,
    Object? drivingDistanceRequests = null,
    Object? userLatitude = freezed,
    Object? userLongitude = freezed,
    Object? nearbyError = freezed,
    Object? searchError = freezed,
  }) {
    return _then(
      _SearchDestinationState(
        results: null == results
            ? _self._results
            : results // ignore: cast_nullable_to_non_nullable
                  as List<Place>,
        allNearbyPlaces: null == allNearbyPlaces
            ? _self._allNearbyPlaces
            : allNearbyPlaces // ignore: cast_nullable_to_non_nullable
                  as List<Place>,
        displayedCount: null == displayedCount
            ? _self.displayedCount
            : displayedCount // ignore: cast_nullable_to_non_nullable
                  as int,
        currentNearbyPage: null == currentNearbyPage
            ? _self.currentNearbyPage
            : currentNearbyPage // ignore: cast_nullable_to_non_nullable
                  as int,
        isLoadingMoreNearby: null == isLoadingMoreNearby
            ? _self.isLoadingMoreNearby
            : isLoadingMoreNearby // ignore: cast_nullable_to_non_nullable
                  as bool,
        hasMoreNearbyPages: null == hasMoreNearbyPages
            ? _self.hasMoreNearbyPages
            : hasMoreNearbyPages // ignore: cast_nullable_to_non_nullable
                  as bool,
        isSearching: null == isSearching
            ? _self.isSearching
            : isSearching // ignore: cast_nullable_to_non_nullable
                  as bool,
        isLoadingNearby: null == isLoadingNearby
            ? _self.isLoadingNearby
            : isLoadingNearby // ignore: cast_nullable_to_non_nullable
                  as bool,
        drivingDistances: null == drivingDistances
            ? _self._drivingDistances
            : drivingDistances // ignore: cast_nullable_to_non_nullable
                  as Map<String, double>,
        drivingDistanceRequests: null == drivingDistanceRequests
            ? _self._drivingDistanceRequests
            : drivingDistanceRequests // ignore: cast_nullable_to_non_nullable
                  as Set<String>,
        userLatitude: freezed == userLatitude
            ? _self.userLatitude
            : userLatitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        userLongitude: freezed == userLongitude
            ? _self.userLongitude
            : userLongitude // ignore: cast_nullable_to_non_nullable
                  as double?,
        nearbyError: freezed == nearbyError
            ? _self.nearbyError
            : nearbyError // ignore: cast_nullable_to_non_nullable
                  as String?,
        searchError: freezed == searchError
            ? _self.searchError
            : searchError // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}
