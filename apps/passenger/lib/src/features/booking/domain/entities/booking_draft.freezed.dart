// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'booking_draft.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BookingDraft {
  Place get destination;
  String? get pickupAddress;
  int get tipAmount;
  String get notes;
  int get passengerCount;

  /// Create a copy of BookingDraft
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $BookingDraftCopyWith<BookingDraft> get copyWith =>
      _$BookingDraftCopyWithImpl<BookingDraft>(
        this as BookingDraft,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as BookingDraft;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is BookingDraft &&
            (identical(other.destination, _this.destination) ||
                other.destination == _this.destination) &&
            (identical(other.pickupAddress, _this.pickupAddress) ||
                other.pickupAddress == _this.pickupAddress) &&
            (identical(other.tipAmount, _this.tipAmount) ||
                other.tipAmount == _this.tipAmount) &&
            (identical(other.notes, _this.notes) ||
                other.notes == _this.notes) &&
            (identical(other.passengerCount, _this.passengerCount) ||
                other.passengerCount == _this.passengerCount));
  }

  @override
  int get hashCode {
    final _this = this as BookingDraft;
    return Object.hash(
      runtimeType,
      _this.destination,
      _this.pickupAddress,
      _this.tipAmount,
      _this.notes,
      _this.passengerCount,
    );
  }

  @override
  String toString() {
    final _this = this as BookingDraft;
    return 'BookingDraft(destination: ${_this.destination}, pickupAddress: ${_this.pickupAddress}, tipAmount: ${_this.tipAmount}, notes: ${_this.notes}, passengerCount: ${_this.passengerCount})';
  }
}

/// @nodoc
abstract mixin class $BookingDraftCopyWith<$Res> {
  factory $BookingDraftCopyWith(
    BookingDraft value,
    $Res Function(BookingDraft) _then,
  ) = _$BookingDraftCopyWithImpl;
  @useResult
  $Res call({
    Place destination,
    String? pickupAddress,
    int tipAmount,
    String notes,
    int passengerCount,
  });

  $PlaceCopyWith<$Res> get destination;
}

/// @nodoc
class _$BookingDraftCopyWithImpl<$Res> implements $BookingDraftCopyWith<$Res> {
  _$BookingDraftCopyWithImpl(this._self, this._then);

  final BookingDraft _self;
  final $Res Function(BookingDraft) _then;

  /// Create a copy of BookingDraft
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? destination = null,
    Object? pickupAddress = freezed,
    Object? tipAmount = null,
    Object? notes = null,
    Object? passengerCount = null,
  }) {
    return _then(
      BookingDraft(
        destination: null == destination
            ? _self.destination
            : destination // ignore: cast_nullable_to_non_nullable
                  as Place,
        pickupAddress: freezed == pickupAddress
            ? _self.pickupAddress
            : pickupAddress // ignore: cast_nullable_to_non_nullable
                  as String?,
        tipAmount: null == tipAmount
            ? _self.tipAmount
            : tipAmount // ignore: cast_nullable_to_non_nullable
                  as int,
        notes: null == notes
            ? _self.notes
            : notes // ignore: cast_nullable_to_non_nullable
                  as String,
        passengerCount: null == passengerCount
            ? _self.passengerCount
            : passengerCount // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }

  /// Create a copy of BookingDraft
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $PlaceCopyWith<$Res> get destination {
    return $PlaceCopyWith<$Res>(_self.destination, (value) {
      return _then(_self.copyWith(destination: value));
    });
  }
}

/// @nodoc

class _BookingDraft implements BookingDraft {
  const _BookingDraft({
    required this.destination,
    this.pickupAddress,
    this.tipAmount = 0,
    this.notes = '',
    this.passengerCount = 1,
  });

  @override
  final Place destination;
  @override
  final String? pickupAddress;
  @override
  @JsonKey()
  final int tipAmount;
  @override
  @JsonKey()
  final String notes;
  @override
  @JsonKey()
  final int passengerCount;

  /// Create a copy of BookingDraft
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$BookingDraftCopyWith<_BookingDraft> get copyWith =>
      __$BookingDraftCopyWithImpl<_BookingDraft>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _BookingDraft &&
            (identical(other.destination, destination) ||
                other.destination == destination) &&
            (identical(other.pickupAddress, pickupAddress) ||
                other.pickupAddress == pickupAddress) &&
            (identical(other.tipAmount, tipAmount) ||
                other.tipAmount == tipAmount) &&
            (identical(other.notes, notes) || other.notes == notes) &&
            (identical(other.passengerCount, passengerCount) ||
                other.passengerCount == passengerCount));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      destination,
      pickupAddress,
      tipAmount,
      notes,
      passengerCount,
    );
  }

  @override
  String toString() {
    return 'BookingDraft(destination: $destination, pickupAddress: $pickupAddress, tipAmount: $tipAmount, notes: $notes, passengerCount: $passengerCount)';
  }
}

/// @nodoc
abstract mixin class _$BookingDraftCopyWith<$Res>
    implements $BookingDraftCopyWith<$Res> {
  factory _$BookingDraftCopyWith(
    _BookingDraft value,
    $Res Function(_BookingDraft) _then,
  ) = __$BookingDraftCopyWithImpl;
  @override
  @useResult
  $Res call({
    Place destination,
    String? pickupAddress,
    int tipAmount,
    String notes,
    int passengerCount,
  });

  @override
  $PlaceCopyWith<$Res> get destination;
}

/// @nodoc
class __$BookingDraftCopyWithImpl<$Res>
    implements _$BookingDraftCopyWith<$Res> {
  __$BookingDraftCopyWithImpl(this._self, this._then);

  final _BookingDraft _self;
  final $Res Function(_BookingDraft) _then;

  /// Create a copy of BookingDraft
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? destination = null,
    Object? pickupAddress = freezed,
    Object? tipAmount = null,
    Object? notes = null,
    Object? passengerCount = null,
  }) {
    return _then(
      _BookingDraft(
        destination: null == destination
            ? _self.destination
            : destination // ignore: cast_nullable_to_non_nullable
                  as Place,
        pickupAddress: freezed == pickupAddress
            ? _self.pickupAddress
            : pickupAddress // ignore: cast_nullable_to_non_nullable
                  as String?,
        tipAmount: null == tipAmount
            ? _self.tipAmount
            : tipAmount // ignore: cast_nullable_to_non_nullable
                  as int,
        notes: null == notes
            ? _self.notes
            : notes // ignore: cast_nullable_to_non_nullable
                  as String,
        passengerCount: null == passengerCount
            ? _self.passengerCount
            : passengerCount // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }

  /// Create a copy of BookingDraft
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $PlaceCopyWith<$Res> get destination {
    return $PlaceCopyWith<$Res>(_self.destination, (value) {
      return _then(_self.copyWith(destination: value));
    });
  }
}
