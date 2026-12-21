// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'saved_places_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SavedPlacesState {
  List<SavedPlace> get places;
  bool get isLoading;
  String? get errorMessage;
  SavedPlacesErrorSource? get errorSource;

  /// Create a copy of SavedPlacesState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SavedPlacesStateCopyWith<SavedPlacesState> get copyWith =>
      _$SavedPlacesStateCopyWithImpl<SavedPlacesState>(
        this as SavedPlacesState,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as SavedPlacesState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SavedPlacesState &&
            const DeepCollectionEquality().equals(other.places, _this.places) &&
            (identical(other.isLoading, _this.isLoading) ||
                other.isLoading == _this.isLoading) &&
            (identical(other.errorMessage, _this.errorMessage) ||
                other.errorMessage == _this.errorMessage) &&
            (identical(other.errorSource, _this.errorSource) ||
                other.errorSource == _this.errorSource));
  }

  @override
  int get hashCode {
    final _this = this as SavedPlacesState;
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_this.places),
      _this.isLoading,
      _this.errorMessage,
      _this.errorSource,
    );
  }

  @override
  String toString() {
    final _this = this as SavedPlacesState;
    return 'SavedPlacesState(places: ${_this.places}, isLoading: ${_this.isLoading}, errorMessage: ${_this.errorMessage}, errorSource: ${_this.errorSource})';
  }
}

/// @nodoc
abstract mixin class $SavedPlacesStateCopyWith<$Res> {
  factory $SavedPlacesStateCopyWith(
    SavedPlacesState value,
    $Res Function(SavedPlacesState) _then,
  ) = _$SavedPlacesStateCopyWithImpl;
  @useResult
  $Res call({
    List<SavedPlace> places,
    bool isLoading,
    String? errorMessage,
    SavedPlacesErrorSource? errorSource,
  });
}

/// @nodoc
class _$SavedPlacesStateCopyWithImpl<$Res>
    implements $SavedPlacesStateCopyWith<$Res> {
  _$SavedPlacesStateCopyWithImpl(this._self, this._then);

  final SavedPlacesState _self;
  final $Res Function(SavedPlacesState) _then;

  /// Create a copy of SavedPlacesState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? places = null,
    Object? isLoading = null,
    Object? errorMessage = freezed,
    Object? errorSource = freezed,
  }) {
    return _then(
      SavedPlacesState(
        places: null == places
            ? _self.places
            : places // ignore: cast_nullable_to_non_nullable
                  as List<SavedPlace>,
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        errorSource: freezed == errorSource
            ? _self.errorSource
            : errorSource // ignore: cast_nullable_to_non_nullable
                  as SavedPlacesErrorSource?,
      ),
    );
  }
}

/// @nodoc

class _SavedPlacesState extends SavedPlacesState {
  const _SavedPlacesState({
    List<SavedPlace> places = const <SavedPlace>[],
    this.isLoading = true,
    this.errorMessage,
    this.errorSource,
  }) : _places = places,
       super._();

  final List<SavedPlace> _places;
  @override
  @JsonKey()
  List<SavedPlace> get places {
    if (_places is EqualUnmodifiableListView) return _places;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_places);
  }

  @override
  @JsonKey()
  final bool isLoading;
  @override
  final String? errorMessage;
  @override
  final SavedPlacesErrorSource? errorSource;

  /// Create a copy of SavedPlacesState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$SavedPlacesStateCopyWith<_SavedPlacesState> get copyWith =>
      __$SavedPlacesStateCopyWithImpl<_SavedPlacesState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _SavedPlacesState &&
            const DeepCollectionEquality().equals(other.places, _places) &&
            (identical(other.isLoading, isLoading) ||
                other.isLoading == isLoading) &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage) &&
            (identical(other.errorSource, errorSource) ||
                other.errorSource == errorSource));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_places),
      isLoading,
      errorMessage,
      errorSource,
    );
  }

  @override
  String toString() {
    return 'SavedPlacesState(places: $places, isLoading: $isLoading, errorMessage: $errorMessage, errorSource: $errorSource)';
  }
}

/// @nodoc
abstract mixin class _$SavedPlacesStateCopyWith<$Res>
    implements $SavedPlacesStateCopyWith<$Res> {
  factory _$SavedPlacesStateCopyWith(
    _SavedPlacesState value,
    $Res Function(_SavedPlacesState) _then,
  ) = __$SavedPlacesStateCopyWithImpl;
  @override
  @useResult
  $Res call({
    List<SavedPlace> places,
    bool isLoading,
    String? errorMessage,
    SavedPlacesErrorSource? errorSource,
  });
}

/// @nodoc
class __$SavedPlacesStateCopyWithImpl<$Res>
    implements _$SavedPlacesStateCopyWith<$Res> {
  __$SavedPlacesStateCopyWithImpl(this._self, this._then);

  final _SavedPlacesState _self;
  final $Res Function(_SavedPlacesState) _then;

  /// Create a copy of SavedPlacesState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? places = null,
    Object? isLoading = null,
    Object? errorMessage = freezed,
    Object? errorSource = freezed,
  }) {
    return _then(
      _SavedPlacesState(
        places: null == places
            ? _self._places
            : places // ignore: cast_nullable_to_non_nullable
                  as List<SavedPlace>,
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        errorSource: freezed == errorSource
            ? _self.errorSource
            : errorSource // ignore: cast_nullable_to_non_nullable
                  as SavedPlacesErrorSource?,
      ),
    );
  }
}
