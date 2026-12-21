// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'home_data.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$HomeData {
  String get currentAddress;
  List<RecentLocation> get recentLocations;

  /// Create a copy of HomeData
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $HomeDataCopyWith<HomeData> get copyWith =>
      _$HomeDataCopyWithImpl<HomeData>(this as HomeData, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as HomeData;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is HomeData &&
            (identical(other.currentAddress, _this.currentAddress) ||
                other.currentAddress == _this.currentAddress) &&
            const DeepCollectionEquality().equals(
              other.recentLocations,
              _this.recentLocations,
            ));
  }

  @override
  int get hashCode {
    final _this = this as HomeData;
    return Object.hash(
      runtimeType,
      _this.currentAddress,
      const DeepCollectionEquality().hash(_this.recentLocations),
    );
  }

  @override
  String toString() {
    final _this = this as HomeData;
    return 'HomeData(currentAddress: ${_this.currentAddress}, recentLocations: ${_this.recentLocations})';
  }
}

/// @nodoc
abstract mixin class $HomeDataCopyWith<$Res> {
  factory $HomeDataCopyWith(HomeData value, $Res Function(HomeData) _then) =
      _$HomeDataCopyWithImpl;
  @useResult
  $Res call({String currentAddress, List<RecentLocation> recentLocations});
}

/// @nodoc
class _$HomeDataCopyWithImpl<$Res> implements $HomeDataCopyWith<$Res> {
  _$HomeDataCopyWithImpl(this._self, this._then);

  final HomeData _self;
  final $Res Function(HomeData) _then;

  /// Create a copy of HomeData
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? currentAddress = null, Object? recentLocations = null}) {
    return _then(
      HomeData(
        currentAddress: null == currentAddress
            ? _self.currentAddress
            : currentAddress // ignore: cast_nullable_to_non_nullable
                  as String,
        recentLocations: null == recentLocations
            ? _self.recentLocations
            : recentLocations // ignore: cast_nullable_to_non_nullable
                  as List<RecentLocation>,
      ),
    );
  }
}

/// @nodoc

class _HomeData implements HomeData {
  const _HomeData({
    required this.currentAddress,
    required List<RecentLocation> recentLocations,
  }) : _recentLocations = recentLocations;

  @override
  final String currentAddress;
  final List<RecentLocation> _recentLocations;
  @override
  List<RecentLocation> get recentLocations {
    if (_recentLocations is EqualUnmodifiableListView) return _recentLocations;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_recentLocations);
  }

  /// Create a copy of HomeData
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$HomeDataCopyWith<_HomeData> get copyWith =>
      __$HomeDataCopyWithImpl<_HomeData>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _HomeData &&
            (identical(other.currentAddress, currentAddress) ||
                other.currentAddress == currentAddress) &&
            const DeepCollectionEquality().equals(
              other.recentLocations,
              _recentLocations,
            ));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      currentAddress,
      const DeepCollectionEquality().hash(_recentLocations),
    );
  }

  @override
  String toString() {
    return 'HomeData(currentAddress: $currentAddress, recentLocations: $recentLocations)';
  }
}

/// @nodoc
abstract mixin class _$HomeDataCopyWith<$Res>
    implements $HomeDataCopyWith<$Res> {
  factory _$HomeDataCopyWith(_HomeData value, $Res Function(_HomeData) _then) =
      __$HomeDataCopyWithImpl;
  @override
  @useResult
  $Res call({String currentAddress, List<RecentLocation> recentLocations});
}

/// @nodoc
class __$HomeDataCopyWithImpl<$Res> implements _$HomeDataCopyWith<$Res> {
  __$HomeDataCopyWithImpl(this._self, this._then);

  final _HomeData _self;
  final $Res Function(_HomeData) _then;

  /// Create a copy of HomeData
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? currentAddress = null, Object? recentLocations = null}) {
    return _then(
      _HomeData(
        currentAddress: null == currentAddress
            ? _self.currentAddress
            : currentAddress // ignore: cast_nullable_to_non_nullable
                  as String,
        recentLocations: null == recentLocations
            ? _self._recentLocations
            : recentLocations // ignore: cast_nullable_to_non_nullable
                  as List<RecentLocation>,
      ),
    );
  }
}
