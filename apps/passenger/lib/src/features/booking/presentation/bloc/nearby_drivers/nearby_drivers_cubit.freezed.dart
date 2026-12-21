// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'nearby_drivers_cubit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$NearbyDriversState {
  List<Driver> get drivers;
  bool get isLoading;
  bool get hasLoaded;
  String? get errorMessage;

  /// Create a copy of NearbyDriversState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $NearbyDriversStateCopyWith<NearbyDriversState> get copyWith =>
      _$NearbyDriversStateCopyWithImpl<NearbyDriversState>(
        this as NearbyDriversState,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as NearbyDriversState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is NearbyDriversState &&
            const DeepCollectionEquality().equals(
              other.drivers,
              _this.drivers,
            ) &&
            (identical(other.isLoading, _this.isLoading) ||
                other.isLoading == _this.isLoading) &&
            (identical(other.hasLoaded, _this.hasLoaded) ||
                other.hasLoaded == _this.hasLoaded) &&
            (identical(other.errorMessage, _this.errorMessage) ||
                other.errorMessage == _this.errorMessage));
  }

  @override
  int get hashCode {
    final _this = this as NearbyDriversState;
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_this.drivers),
      _this.isLoading,
      _this.hasLoaded,
      _this.errorMessage,
    );
  }

  @override
  String toString() {
    final _this = this as NearbyDriversState;
    return 'NearbyDriversState(drivers: ${_this.drivers}, isLoading: ${_this.isLoading}, hasLoaded: ${_this.hasLoaded}, errorMessage: ${_this.errorMessage})';
  }
}

/// @nodoc
abstract mixin class $NearbyDriversStateCopyWith<$Res> {
  factory $NearbyDriversStateCopyWith(
    NearbyDriversState value,
    $Res Function(NearbyDriversState) _then,
  ) = _$NearbyDriversStateCopyWithImpl;
  @useResult
  $Res call({
    List<Driver> drivers,
    bool isLoading,
    bool hasLoaded,
    String? errorMessage,
  });
}

/// @nodoc
class _$NearbyDriversStateCopyWithImpl<$Res>
    implements $NearbyDriversStateCopyWith<$Res> {
  _$NearbyDriversStateCopyWithImpl(this._self, this._then);

  final NearbyDriversState _self;
  final $Res Function(NearbyDriversState) _then;

  /// Create a copy of NearbyDriversState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? drivers = null,
    Object? isLoading = null,
    Object? hasLoaded = null,
    Object? errorMessage = freezed,
  }) {
    return _then(
      NearbyDriversState(
        drivers: null == drivers
            ? _self.drivers
            : drivers // ignore: cast_nullable_to_non_nullable
                  as List<Driver>,
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        hasLoaded: null == hasLoaded
            ? _self.hasLoaded
            : hasLoaded // ignore: cast_nullable_to_non_nullable
                  as bool,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _NearbyDriversState implements NearbyDriversState {
  const _NearbyDriversState({
    List<Driver> drivers = const <Driver>[],
    this.isLoading = false,
    this.hasLoaded = false,
    this.errorMessage,
  }) : _drivers = drivers;

  final List<Driver> _drivers;
  @override
  @JsonKey()
  List<Driver> get drivers {
    if (_drivers is EqualUnmodifiableListView) return _drivers;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_drivers);
  }

  @override
  @JsonKey()
  final bool isLoading;
  @override
  @JsonKey()
  final bool hasLoaded;
  @override
  final String? errorMessage;

  /// Create a copy of NearbyDriversState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$NearbyDriversStateCopyWith<_NearbyDriversState> get copyWith =>
      __$NearbyDriversStateCopyWithImpl<_NearbyDriversState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _NearbyDriversState &&
            const DeepCollectionEquality().equals(other.drivers, _drivers) &&
            (identical(other.isLoading, isLoading) ||
                other.isLoading == isLoading) &&
            (identical(other.hasLoaded, hasLoaded) ||
                other.hasLoaded == hasLoaded) &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_drivers),
      isLoading,
      hasLoaded,
      errorMessage,
    );
  }

  @override
  String toString() {
    return 'NearbyDriversState(drivers: $drivers, isLoading: $isLoading, hasLoaded: $hasLoaded, errorMessage: $errorMessage)';
  }
}

/// @nodoc
abstract mixin class _$NearbyDriversStateCopyWith<$Res>
    implements $NearbyDriversStateCopyWith<$Res> {
  factory _$NearbyDriversStateCopyWith(
    _NearbyDriversState value,
    $Res Function(_NearbyDriversState) _then,
  ) = __$NearbyDriversStateCopyWithImpl;
  @override
  @useResult
  $Res call({
    List<Driver> drivers,
    bool isLoading,
    bool hasLoaded,
    String? errorMessage,
  });
}

/// @nodoc
class __$NearbyDriversStateCopyWithImpl<$Res>
    implements _$NearbyDriversStateCopyWith<$Res> {
  __$NearbyDriversStateCopyWithImpl(this._self, this._then);

  final _NearbyDriversState _self;
  final $Res Function(_NearbyDriversState) _then;

  /// Create a copy of NearbyDriversState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? drivers = null,
    Object? isLoading = null,
    Object? hasLoaded = null,
    Object? errorMessage = freezed,
  }) {
    return _then(
      _NearbyDriversState(
        drivers: null == drivers
            ? _self._drivers
            : drivers // ignore: cast_nullable_to_non_nullable
                  as List<Driver>,
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        hasLoaded: null == hasLoaded
            ? _self.hasLoaded
            : hasLoaded // ignore: cast_nullable_to_non_nullable
                  as bool,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}
