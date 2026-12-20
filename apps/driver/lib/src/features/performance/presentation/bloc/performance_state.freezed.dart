// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'performance_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PerformanceState {
  PerformanceStats? get stats;

  /// Create a copy of PerformanceState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $PerformanceStateCopyWith<PerformanceState> get copyWith =>
      _$PerformanceStateCopyWithImpl<PerformanceState>(
        this as PerformanceState,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as PerformanceState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is PerformanceState &&
            (identical(other.stats, _this.stats) ||
                other.stats == _this.stats));
  }

  @override
  int get hashCode {
    final _this = this as PerformanceState;
    return Object.hash(runtimeType, _this.stats);
  }

  @override
  String toString() {
    final _this = this as PerformanceState;
    return 'PerformanceState(stats: ${_this.stats})';
  }
}

/// @nodoc
abstract mixin class $PerformanceStateCopyWith<$Res> {
  factory $PerformanceStateCopyWith(
    PerformanceState value,
    $Res Function(PerformanceState) _then,
  ) = _$PerformanceStateCopyWithImpl;
  @useResult
  $Res call({PerformanceStats stats});

  $PerformanceStatsCopyWith<$Res>? get stats;
}

/// @nodoc
class _$PerformanceStateCopyWithImpl<$Res>
    implements $PerformanceStateCopyWith<$Res> {
  _$PerformanceStateCopyWithImpl(this._self, this._then);

  final PerformanceState _self;
  final $Res Function(PerformanceState) _then;

  /// Create a copy of PerformanceState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? stats = null}) {
    return _then(
      _self.copyWith(
        stats: null == stats
            ? _self.stats!
            : stats // ignore: cast_nullable_to_non_nullable
                  as PerformanceStats,
      ),
    );
  }

  /// Create a copy of PerformanceState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $PerformanceStatsCopyWith<$Res>? get stats {
    if (_self.stats == null) {
      return null;
    }

    return $PerformanceStatsCopyWith<$Res>(_self.stats!, (value) {
      return _then(_self.copyWith(stats: value));
    });
  }
}

/// @nodoc

class PerformanceInitial extends PerformanceState {
  const PerformanceInitial({this.stats}) : super._();

  @override
  final PerformanceStats? stats;

  /// Create a copy of PerformanceState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $PerformanceInitialCopyWith<PerformanceInitial> get copyWith =>
      _$PerformanceInitialCopyWithImpl<PerformanceInitial>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is PerformanceInitial &&
            (identical(other.stats, stats) || other.stats == stats));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, stats);
  }

  @override
  String toString() {
    return 'PerformanceState.initial(stats: $stats)';
  }
}

/// @nodoc
abstract mixin class $PerformanceInitialCopyWith<$Res>
    implements $PerformanceStateCopyWith<$Res> {
  factory $PerformanceInitialCopyWith(
    PerformanceInitial value,
    $Res Function(PerformanceInitial) _then,
  ) = _$PerformanceInitialCopyWithImpl;
  @override
  @useResult
  $Res call({PerformanceStats? stats});

  @override
  $PerformanceStatsCopyWith<$Res>? get stats;
}

/// @nodoc
class _$PerformanceInitialCopyWithImpl<$Res>
    implements $PerformanceInitialCopyWith<$Res> {
  _$PerformanceInitialCopyWithImpl(this._self, this._then);

  final PerformanceInitial _self;
  final $Res Function(PerformanceInitial) _then;

  /// Create a copy of PerformanceState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? stats = freezed}) {
    return _then(
      PerformanceInitial(
        stats: freezed == stats
            ? _self.stats
            : stats // ignore: cast_nullable_to_non_nullable
                  as PerformanceStats?,
      ),
    );
  }

  /// Create a copy of PerformanceState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $PerformanceStatsCopyWith<$Res>? get stats {
    if (_self.stats == null) {
      return null;
    }

    return $PerformanceStatsCopyWith<$Res>(_self.stats!, (value) {
      return _then(_self.copyWith(stats: value));
    });
  }
}

/// @nodoc

class PerformanceLoading extends PerformanceState {
  const PerformanceLoading({this.stats}) : super._();

  @override
  final PerformanceStats? stats;

  /// Create a copy of PerformanceState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $PerformanceLoadingCopyWith<PerformanceLoading> get copyWith =>
      _$PerformanceLoadingCopyWithImpl<PerformanceLoading>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is PerformanceLoading &&
            (identical(other.stats, stats) || other.stats == stats));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, stats);
  }

  @override
  String toString() {
    return 'PerformanceState.loading(stats: $stats)';
  }
}

/// @nodoc
abstract mixin class $PerformanceLoadingCopyWith<$Res>
    implements $PerformanceStateCopyWith<$Res> {
  factory $PerformanceLoadingCopyWith(
    PerformanceLoading value,
    $Res Function(PerformanceLoading) _then,
  ) = _$PerformanceLoadingCopyWithImpl;
  @override
  @useResult
  $Res call({PerformanceStats? stats});

  @override
  $PerformanceStatsCopyWith<$Res>? get stats;
}

/// @nodoc
class _$PerformanceLoadingCopyWithImpl<$Res>
    implements $PerformanceLoadingCopyWith<$Res> {
  _$PerformanceLoadingCopyWithImpl(this._self, this._then);

  final PerformanceLoading _self;
  final $Res Function(PerformanceLoading) _then;

  /// Create a copy of PerformanceState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? stats = freezed}) {
    return _then(
      PerformanceLoading(
        stats: freezed == stats
            ? _self.stats
            : stats // ignore: cast_nullable_to_non_nullable
                  as PerformanceStats?,
      ),
    );
  }

  /// Create a copy of PerformanceState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $PerformanceStatsCopyWith<$Res>? get stats {
    if (_self.stats == null) {
      return null;
    }

    return $PerformanceStatsCopyWith<$Res>(_self.stats!, (value) {
      return _then(_self.copyWith(stats: value));
    });
  }
}

/// @nodoc

class PerformanceLoaded extends PerformanceState {
  const PerformanceLoaded(this.stats) : super._();

  @override
  final PerformanceStats stats;

  /// Create a copy of PerformanceState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $PerformanceLoadedCopyWith<PerformanceLoaded> get copyWith =>
      _$PerformanceLoadedCopyWithImpl<PerformanceLoaded>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is PerformanceLoaded &&
            (identical(other.stats, stats) || other.stats == stats));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, stats);
  }

  @override
  String toString() {
    return 'PerformanceState.loaded(stats: $stats)';
  }
}

/// @nodoc
abstract mixin class $PerformanceLoadedCopyWith<$Res>
    implements $PerformanceStateCopyWith<$Res> {
  factory $PerformanceLoadedCopyWith(
    PerformanceLoaded value,
    $Res Function(PerformanceLoaded) _then,
  ) = _$PerformanceLoadedCopyWithImpl;
  @override
  @useResult
  $Res call({PerformanceStats stats});

  @override
  $PerformanceStatsCopyWith<$Res> get stats;
}

/// @nodoc
class _$PerformanceLoadedCopyWithImpl<$Res>
    implements $PerformanceLoadedCopyWith<$Res> {
  _$PerformanceLoadedCopyWithImpl(this._self, this._then);

  final PerformanceLoaded _self;
  final $Res Function(PerformanceLoaded) _then;

  /// Create a copy of PerformanceState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? stats = null}) {
    return _then(
      PerformanceLoaded(
        null == stats
            ? _self.stats
            : stats // ignore: cast_nullable_to_non_nullable
                  as PerformanceStats,
      ),
    );
  }

  /// Create a copy of PerformanceState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $PerformanceStatsCopyWith<$Res> get stats {
    return $PerformanceStatsCopyWith<$Res>(_self.stats, (value) {
      return _then(_self.copyWith(stats: value));
    });
  }
}

/// @nodoc

class PerformanceFailure extends PerformanceState {
  const PerformanceFailure({this.stats, required this.message}) : super._();

  @override
  final PerformanceStats? stats;
  final String message;

  /// Create a copy of PerformanceState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $PerformanceFailureCopyWith<PerformanceFailure> get copyWith =>
      _$PerformanceFailureCopyWithImpl<PerformanceFailure>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is PerformanceFailure &&
            (identical(other.stats, stats) || other.stats == stats) &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, stats, message);
  }

  @override
  String toString() {
    return 'PerformanceState.failure(stats: $stats, message: $message)';
  }
}

/// @nodoc
abstract mixin class $PerformanceFailureCopyWith<$Res>
    implements $PerformanceStateCopyWith<$Res> {
  factory $PerformanceFailureCopyWith(
    PerformanceFailure value,
    $Res Function(PerformanceFailure) _then,
  ) = _$PerformanceFailureCopyWithImpl;
  @override
  @useResult
  $Res call({PerformanceStats? stats, String message});

  @override
  $PerformanceStatsCopyWith<$Res>? get stats;
}

/// @nodoc
class _$PerformanceFailureCopyWithImpl<$Res>
    implements $PerformanceFailureCopyWith<$Res> {
  _$PerformanceFailureCopyWithImpl(this._self, this._then);

  final PerformanceFailure _self;
  final $Res Function(PerformanceFailure) _then;

  /// Create a copy of PerformanceState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? stats = freezed, Object? message = null}) {
    return _then(
      PerformanceFailure(
        stats: freezed == stats
            ? _self.stats
            : stats // ignore: cast_nullable_to_non_nullable
                  as PerformanceStats?,
        message: null == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }

  /// Create a copy of PerformanceState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $PerformanceStatsCopyWith<$Res>? get stats {
    if (_self.stats == null) {
      return null;
    }

    return $PerformanceStatsCopyWith<$Res>(_self.stats!, (value) {
      return _then(_self.copyWith(stats: value));
    });
  }
}
