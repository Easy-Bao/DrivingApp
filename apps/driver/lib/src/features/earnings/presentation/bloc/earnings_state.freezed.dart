// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'earnings_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$EarningsState {
  bool get isLoading;
  EarningsSummary? get data;
  String? get errorMessage;

  /// Create a copy of EarningsState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $EarningsStateCopyWith<EarningsState> get copyWith =>
      _$EarningsStateCopyWithImpl<EarningsState>(
        this as EarningsState,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as EarningsState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is EarningsState &&
            (identical(other.isLoading, _this.isLoading) ||
                other.isLoading == _this.isLoading) &&
            (identical(other.data, _this.data) || other.data == _this.data) &&
            (identical(other.errorMessage, _this.errorMessage) ||
                other.errorMessage == _this.errorMessage));
  }

  @override
  int get hashCode {
    final _this = this as EarningsState;
    return Object.hash(
      runtimeType,
      _this.isLoading,
      _this.data,
      _this.errorMessage,
    );
  }

  @override
  String toString() {
    final _this = this as EarningsState;
    return 'EarningsState(isLoading: ${_this.isLoading}, data: ${_this.data}, errorMessage: ${_this.errorMessage})';
  }
}

/// @nodoc
abstract mixin class $EarningsStateCopyWith<$Res> {
  factory $EarningsStateCopyWith(
    EarningsState value,
    $Res Function(EarningsState) _then,
  ) = _$EarningsStateCopyWithImpl;
  @useResult
  $Res call({bool isLoading, EarningsSummary? data, String? errorMessage});

  $EarningsSummaryCopyWith<$Res>? get data;
}

/// @nodoc
class _$EarningsStateCopyWithImpl<$Res>
    implements $EarningsStateCopyWith<$Res> {
  _$EarningsStateCopyWithImpl(this._self, this._then);

  final EarningsState _self;
  final $Res Function(EarningsState) _then;

  /// Create a copy of EarningsState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? isLoading = null,
    Object? data = freezed,
    Object? errorMessage = freezed,
  }) {
    return _then(
      EarningsState(
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        data: freezed == data
            ? _self.data
            : data // ignore: cast_nullable_to_non_nullable
                  as EarningsSummary?,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }

  /// Create a copy of EarningsState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $EarningsSummaryCopyWith<$Res>? get data {
    if (_self.data == null) {
      return null;
    }

    return $EarningsSummaryCopyWith<$Res>(_self.data!, (value) {
      return _then(_self.copyWith(data: value));
    });
  }
}

/// @nodoc

class _EarningsState implements EarningsState {
  const _EarningsState({this.isLoading = false, this.data, this.errorMessage});

  @override
  @JsonKey()
  final bool isLoading;
  @override
  final EarningsSummary? data;
  @override
  final String? errorMessage;

  /// Create a copy of EarningsState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$EarningsStateCopyWith<_EarningsState> get copyWith =>
      __$EarningsStateCopyWithImpl<_EarningsState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _EarningsState &&
            (identical(other.isLoading, isLoading) ||
                other.isLoading == isLoading) &&
            (identical(other.data, data) || other.data == data) &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, isLoading, data, errorMessage);
  }

  @override
  String toString() {
    return 'EarningsState(isLoading: $isLoading, data: $data, errorMessage: $errorMessage)';
  }
}

/// @nodoc
abstract mixin class _$EarningsStateCopyWith<$Res>
    implements $EarningsStateCopyWith<$Res> {
  factory _$EarningsStateCopyWith(
    _EarningsState value,
    $Res Function(_EarningsState) _then,
  ) = __$EarningsStateCopyWithImpl;
  @override
  @useResult
  $Res call({bool isLoading, EarningsSummary? data, String? errorMessage});

  @override
  $EarningsSummaryCopyWith<$Res>? get data;
}

/// @nodoc
class __$EarningsStateCopyWithImpl<$Res>
    implements _$EarningsStateCopyWith<$Res> {
  __$EarningsStateCopyWithImpl(this._self, this._then);

  final _EarningsState _self;
  final $Res Function(_EarningsState) _then;

  /// Create a copy of EarningsState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? isLoading = null,
    Object? data = freezed,
    Object? errorMessage = freezed,
  }) {
    return _then(
      _EarningsState(
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        data: freezed == data
            ? _self.data
            : data // ignore: cast_nullable_to_non_nullable
                  as EarningsSummary?,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }

  /// Create a copy of EarningsState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $EarningsSummaryCopyWith<$Res>? get data {
    if (_self.data == null) {
      return null;
    }

    return $EarningsSummaryCopyWith<$Res>(_self.data!, (value) {
      return _then(_self.copyWith(data: value));
    });
  }
}
