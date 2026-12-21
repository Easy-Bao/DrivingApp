// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'credit_summary.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CreditSummary {
  int get balance;
  int get bookingFee;
  bool get canTakeBookings;

  /// Create a copy of CreditSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $CreditSummaryCopyWith<CreditSummary> get copyWith =>
      _$CreditSummaryCopyWithImpl<CreditSummary>(
        this as CreditSummary,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as CreditSummary;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is CreditSummary &&
            (identical(other.balance, _this.balance) ||
                other.balance == _this.balance) &&
            (identical(other.bookingFee, _this.bookingFee) ||
                other.bookingFee == _this.bookingFee) &&
            (identical(other.canTakeBookings, _this.canTakeBookings) ||
                other.canTakeBookings == _this.canTakeBookings));
  }

  @override
  int get hashCode {
    final _this = this as CreditSummary;
    return Object.hash(
      runtimeType,
      _this.balance,
      _this.bookingFee,
      _this.canTakeBookings,
    );
  }

  @override
  String toString() {
    final _this = this as CreditSummary;
    return 'CreditSummary(balance: ${_this.balance}, bookingFee: ${_this.bookingFee}, canTakeBookings: ${_this.canTakeBookings})';
  }
}

/// @nodoc
abstract mixin class $CreditSummaryCopyWith<$Res> {
  factory $CreditSummaryCopyWith(
    CreditSummary value,
    $Res Function(CreditSummary) _then,
  ) = _$CreditSummaryCopyWithImpl;
  @useResult
  $Res call({int balance, int bookingFee, bool canTakeBookings});
}

/// @nodoc
class _$CreditSummaryCopyWithImpl<$Res>
    implements $CreditSummaryCopyWith<$Res> {
  _$CreditSummaryCopyWithImpl(this._self, this._then);

  final CreditSummary _self;
  final $Res Function(CreditSummary) _then;

  /// Create a copy of CreditSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? balance = null,
    Object? bookingFee = null,
    Object? canTakeBookings = null,
  }) {
    return _then(
      CreditSummary(
        balance: null == balance
            ? _self.balance
            : balance // ignore: cast_nullable_to_non_nullable
                  as int,
        bookingFee: null == bookingFee
            ? _self.bookingFee
            : bookingFee // ignore: cast_nullable_to_non_nullable
                  as int,
        canTakeBookings: null == canTakeBookings
            ? _self.canTakeBookings
            : canTakeBookings // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

class _CreditSummary extends CreditSummary {
  const _CreditSummary({
    required this.balance,
    required this.bookingFee,
    required this.canTakeBookings,
  }) : super._();

  @override
  final int balance;
  @override
  final int bookingFee;
  @override
  final bool canTakeBookings;

  /// Create a copy of CreditSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$CreditSummaryCopyWith<_CreditSummary> get copyWith =>
      __$CreditSummaryCopyWithImpl<_CreditSummary>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _CreditSummary &&
            (identical(other.balance, balance) || other.balance == balance) &&
            (identical(other.bookingFee, bookingFee) ||
                other.bookingFee == bookingFee) &&
            (identical(other.canTakeBookings, canTakeBookings) ||
                other.canTakeBookings == canTakeBookings));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, balance, bookingFee, canTakeBookings);
  }

  @override
  String toString() {
    return 'CreditSummary(balance: $balance, bookingFee: $bookingFee, canTakeBookings: $canTakeBookings)';
  }
}

/// @nodoc
abstract mixin class _$CreditSummaryCopyWith<$Res>
    implements $CreditSummaryCopyWith<$Res> {
  factory _$CreditSummaryCopyWith(
    _CreditSummary value,
    $Res Function(_CreditSummary) _then,
  ) = __$CreditSummaryCopyWithImpl;
  @override
  @useResult
  $Res call({int balance, int bookingFee, bool canTakeBookings});
}

/// @nodoc
class __$CreditSummaryCopyWithImpl<$Res>
    implements _$CreditSummaryCopyWith<$Res> {
  __$CreditSummaryCopyWithImpl(this._self, this._then);

  final _CreditSummary _self;
  final $Res Function(_CreditSummary) _then;

  /// Create a copy of CreditSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? balance = null,
    Object? bookingFee = null,
    Object? canTakeBookings = null,
  }) {
    return _then(
      _CreditSummary(
        balance: null == balance
            ? _self.balance
            : balance // ignore: cast_nullable_to_non_nullable
                  as int,
        bookingFee: null == bookingFee
            ? _self.bookingFee
            : bookingFee // ignore: cast_nullable_to_non_nullable
                  as int,
        canTakeBookings: null == canTakeBookings
            ? _self.canTakeBookings
            : canTakeBookings // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}
