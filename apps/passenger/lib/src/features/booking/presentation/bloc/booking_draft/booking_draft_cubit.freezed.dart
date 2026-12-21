// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'booking_draft_cubit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BookingDraftState {
  BookingDraft? get draft;

  /// Create a copy of BookingDraftState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $BookingDraftStateCopyWith<BookingDraftState> get copyWith =>
      _$BookingDraftStateCopyWithImpl<BookingDraftState>(
        this as BookingDraftState,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as BookingDraftState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is BookingDraftState &&
            (identical(other.draft, _this.draft) ||
                other.draft == _this.draft));
  }

  @override
  int get hashCode {
    final _this = this as BookingDraftState;
    return Object.hash(runtimeType, _this.draft);
  }

  @override
  String toString() {
    final _this = this as BookingDraftState;
    return 'BookingDraftState(draft: ${_this.draft})';
  }
}

/// @nodoc
abstract mixin class $BookingDraftStateCopyWith<$Res> {
  factory $BookingDraftStateCopyWith(
    BookingDraftState value,
    $Res Function(BookingDraftState) _then,
  ) = _$BookingDraftStateCopyWithImpl;
  @useResult
  $Res call({BookingDraft? draft});

  $BookingDraftCopyWith<$Res>? get draft;
}

/// @nodoc
class _$BookingDraftStateCopyWithImpl<$Res>
    implements $BookingDraftStateCopyWith<$Res> {
  _$BookingDraftStateCopyWithImpl(this._self, this._then);

  final BookingDraftState _self;
  final $Res Function(BookingDraftState) _then;

  /// Create a copy of BookingDraftState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? draft = freezed}) {
    return _then(
      BookingDraftState(
        draft: freezed == draft
            ? _self.draft
            : draft // ignore: cast_nullable_to_non_nullable
                  as BookingDraft?,
      ),
    );
  }

  /// Create a copy of BookingDraftState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $BookingDraftCopyWith<$Res>? get draft {
    if (_self.draft == null) {
      return null;
    }

    return $BookingDraftCopyWith<$Res>(_self.draft!, (value) {
      return _then(_self.copyWith(draft: value));
    });
  }
}

/// @nodoc

class _BookingDraftState implements BookingDraftState {
  const _BookingDraftState({this.draft});

  @override
  final BookingDraft? draft;

  /// Create a copy of BookingDraftState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$BookingDraftStateCopyWith<_BookingDraftState> get copyWith =>
      __$BookingDraftStateCopyWithImpl<_BookingDraftState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _BookingDraftState &&
            (identical(other.draft, draft) || other.draft == draft));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, draft);
  }

  @override
  String toString() {
    return 'BookingDraftState(draft: $draft)';
  }
}

/// @nodoc
abstract mixin class _$BookingDraftStateCopyWith<$Res>
    implements $BookingDraftStateCopyWith<$Res> {
  factory _$BookingDraftStateCopyWith(
    _BookingDraftState value,
    $Res Function(_BookingDraftState) _then,
  ) = __$BookingDraftStateCopyWithImpl;
  @override
  @useResult
  $Res call({BookingDraft? draft});

  @override
  $BookingDraftCopyWith<$Res>? get draft;
}

/// @nodoc
class __$BookingDraftStateCopyWithImpl<$Res>
    implements _$BookingDraftStateCopyWith<$Res> {
  __$BookingDraftStateCopyWithImpl(this._self, this._then);

  final _BookingDraftState _self;
  final $Res Function(_BookingDraftState) _then;

  /// Create a copy of BookingDraftState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? draft = freezed}) {
    return _then(
      _BookingDraftState(
        draft: freezed == draft
            ? _self.draft
            : draft // ignore: cast_nullable_to_non_nullable
                  as BookingDraft?,
      ),
    );
  }

  /// Create a copy of BookingDraftState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $BookingDraftCopyWith<$Res>? get draft {
    if (_self.draft == null) {
      return null;
    }

    return $BookingDraftCopyWith<$Res>(_self.draft!, (value) {
      return _then(_self.copyWith(draft: value));
    });
  }
}
