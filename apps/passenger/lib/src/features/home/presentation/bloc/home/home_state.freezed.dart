// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'home_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$HomeState {
  bool get isLoading;
  String get currentAddress;
  String get locationErrorMessage;
  List<RecentLocation> get recentLocations;
  List<String> get nearbyPlaceNames;

  /// Create a copy of HomeState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $HomeStateCopyWith<HomeState> get copyWith =>
      _$HomeStateCopyWithImpl<HomeState>(this as HomeState, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as HomeState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is HomeState &&
            (identical(other.isLoading, _this.isLoading) ||
                other.isLoading == _this.isLoading) &&
            (identical(other.currentAddress, _this.currentAddress) ||
                other.currentAddress == _this.currentAddress) &&
            (identical(
                  other.locationErrorMessage,
                  _this.locationErrorMessage,
                ) ||
                other.locationErrorMessage == _this.locationErrorMessage) &&
            const DeepCollectionEquality().equals(
              other.recentLocations,
              _this.recentLocations,
            ) &&
            const DeepCollectionEquality().equals(
              other.nearbyPlaceNames,
              _this.nearbyPlaceNames,
            ));
  }

  @override
  int get hashCode {
    final _this = this as HomeState;
    return Object.hash(
      runtimeType,
      _this.isLoading,
      _this.currentAddress,
      _this.locationErrorMessage,
      const DeepCollectionEquality().hash(_this.recentLocations),
      const DeepCollectionEquality().hash(_this.nearbyPlaceNames),
    );
  }

  @override
  String toString() {
    final _this = this as HomeState;
    return 'HomeState(isLoading: ${_this.isLoading}, currentAddress: ${_this.currentAddress}, locationErrorMessage: ${_this.locationErrorMessage}, recentLocations: ${_this.recentLocations}, nearbyPlaceNames: ${_this.nearbyPlaceNames})';
  }
}

/// @nodoc
abstract mixin class $HomeStateCopyWith<$Res> {
  factory $HomeStateCopyWith(HomeState value, $Res Function(HomeState) _then) =
      _$HomeStateCopyWithImpl;
  @useResult
  $Res call({
    bool isLoading,
    String currentAddress,
    String locationErrorMessage,
    List<RecentLocation> recentLocations,
    List<String> nearbyPlaceNames,
  });
}

/// @nodoc
class _$HomeStateCopyWithImpl<$Res> implements $HomeStateCopyWith<$Res> {
  _$HomeStateCopyWithImpl(this._self, this._then);

  final HomeState _self;
  final $Res Function(HomeState) _then;

  /// Create a copy of HomeState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? isLoading = null,
    Object? currentAddress = null,
    Object? locationErrorMessage = null,
    Object? recentLocations = null,
    Object? nearbyPlaceNames = null,
  }) {
    return _then(
      HomeState(
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        currentAddress: null == currentAddress
            ? _self.currentAddress
            : currentAddress // ignore: cast_nullable_to_non_nullable
                  as String,
        locationErrorMessage: null == locationErrorMessage
            ? _self.locationErrorMessage
            : locationErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String,
        recentLocations: null == recentLocations
            ? _self.recentLocations
            : recentLocations // ignore: cast_nullable_to_non_nullable
                  as List<RecentLocation>,
        nearbyPlaceNames: null == nearbyPlaceNames
            ? _self.nearbyPlaceNames
            : nearbyPlaceNames // ignore: cast_nullable_to_non_nullable
                  as List<String>,
      ),
    );
  }
}

/// @nodoc

class _HomeState implements HomeState {
  const _HomeState({
    this.isLoading = false,
    this.currentAddress = '',
    this.locationErrorMessage = '',
    List<RecentLocation> recentLocations = const <RecentLocation>[],
    List<String> nearbyPlaceNames = const <String>[],
  }) : _recentLocations = recentLocations,
       _nearbyPlaceNames = nearbyPlaceNames;

  @override
  @JsonKey()
  final bool isLoading;
  @override
  @JsonKey()
  final String currentAddress;
  @override
  @JsonKey()
  final String locationErrorMessage;
  final List<RecentLocation> _recentLocations;
  @override
  @JsonKey()
  List<RecentLocation> get recentLocations {
    if (_recentLocations is EqualUnmodifiableListView) return _recentLocations;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_recentLocations);
  }

  final List<String> _nearbyPlaceNames;
  @override
  @JsonKey()
  List<String> get nearbyPlaceNames {
    if (_nearbyPlaceNames is EqualUnmodifiableListView)
      return _nearbyPlaceNames;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_nearbyPlaceNames);
  }

  /// Create a copy of HomeState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$HomeStateCopyWith<_HomeState> get copyWith =>
      __$HomeStateCopyWithImpl<_HomeState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _HomeState &&
            (identical(other.isLoading, isLoading) ||
                other.isLoading == isLoading) &&
            (identical(other.currentAddress, currentAddress) ||
                other.currentAddress == currentAddress) &&
            (identical(other.locationErrorMessage, locationErrorMessage) ||
                other.locationErrorMessage == locationErrorMessage) &&
            const DeepCollectionEquality().equals(
              other.recentLocations,
              _recentLocations,
            ) &&
            const DeepCollectionEquality().equals(
              other.nearbyPlaceNames,
              _nearbyPlaceNames,
            ));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      isLoading,
      currentAddress,
      locationErrorMessage,
      const DeepCollectionEquality().hash(_recentLocations),
      const DeepCollectionEquality().hash(_nearbyPlaceNames),
    );
  }

  @override
  String toString() {
    return 'HomeState(isLoading: $isLoading, currentAddress: $currentAddress, locationErrorMessage: $locationErrorMessage, recentLocations: $recentLocations, nearbyPlaceNames: $nearbyPlaceNames)';
  }
}

/// @nodoc
abstract mixin class _$HomeStateCopyWith<$Res>
    implements $HomeStateCopyWith<$Res> {
  factory _$HomeStateCopyWith(
    _HomeState value,
    $Res Function(_HomeState) _then,
  ) = __$HomeStateCopyWithImpl;
  @override
  @useResult
  $Res call({
    bool isLoading,
    String currentAddress,
    String locationErrorMessage,
    List<RecentLocation> recentLocations,
    List<String> nearbyPlaceNames,
  });
}

/// @nodoc
class __$HomeStateCopyWithImpl<$Res> implements _$HomeStateCopyWith<$Res> {
  __$HomeStateCopyWithImpl(this._self, this._then);

  final _HomeState _self;
  final $Res Function(_HomeState) _then;

  /// Create a copy of HomeState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? isLoading = null,
    Object? currentAddress = null,
    Object? locationErrorMessage = null,
    Object? recentLocations = null,
    Object? nearbyPlaceNames = null,
  }) {
    return _then(
      _HomeState(
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        currentAddress: null == currentAddress
            ? _self.currentAddress
            : currentAddress // ignore: cast_nullable_to_non_nullable
                  as String,
        locationErrorMessage: null == locationErrorMessage
            ? _self.locationErrorMessage
            : locationErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String,
        recentLocations: null == recentLocations
            ? _self._recentLocations
            : recentLocations // ignore: cast_nullable_to_non_nullable
                  as List<RecentLocation>,
        nearbyPlaceNames: null == nearbyPlaceNames
            ? _self._nearbyPlaceNames
            : nearbyPlaceNames // ignore: cast_nullable_to_non_nullable
                  as List<String>,
      ),
    );
  }
}
