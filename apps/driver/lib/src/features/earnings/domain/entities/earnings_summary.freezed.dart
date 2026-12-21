// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'earnings_summary.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$EarningsSummary {
  EarningsPeriodSummary get daily;
  EarningsPeriodSummary get weekly;
  EarningsPeriodSummary get monthly;

  /// Create a copy of EarningsSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $EarningsSummaryCopyWith<EarningsSummary> get copyWith =>
      _$EarningsSummaryCopyWithImpl<EarningsSummary>(
        this as EarningsSummary,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as EarningsSummary;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is EarningsSummary &&
            (identical(other.daily, _this.daily) ||
                other.daily == _this.daily) &&
            (identical(other.weekly, _this.weekly) ||
                other.weekly == _this.weekly) &&
            (identical(other.monthly, _this.monthly) ||
                other.monthly == _this.monthly));
  }

  @override
  int get hashCode {
    final _this = this as EarningsSummary;
    return Object.hash(runtimeType, _this.daily, _this.weekly, _this.monthly);
  }

  @override
  String toString() {
    final _this = this as EarningsSummary;
    return 'EarningsSummary(daily: ${_this.daily}, weekly: ${_this.weekly}, monthly: ${_this.monthly})';
  }
}

/// @nodoc
abstract mixin class $EarningsSummaryCopyWith<$Res> {
  factory $EarningsSummaryCopyWith(
    EarningsSummary value,
    $Res Function(EarningsSummary) _then,
  ) = _$EarningsSummaryCopyWithImpl;
  @useResult
  $Res call({
    EarningsPeriodSummary daily,
    EarningsPeriodSummary weekly,
    EarningsPeriodSummary monthly,
  });

  $EarningsPeriodSummaryCopyWith<$Res> get daily;
  $EarningsPeriodSummaryCopyWith<$Res> get weekly;
  $EarningsPeriodSummaryCopyWith<$Res> get monthly;
}

/// @nodoc
class _$EarningsSummaryCopyWithImpl<$Res>
    implements $EarningsSummaryCopyWith<$Res> {
  _$EarningsSummaryCopyWithImpl(this._self, this._then);

  final EarningsSummary _self;
  final $Res Function(EarningsSummary) _then;

  /// Create a copy of EarningsSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? daily = null,
    Object? weekly = null,
    Object? monthly = null,
  }) {
    return _then(
      EarningsSummary(
        daily: null == daily
            ? _self.daily
            : daily // ignore: cast_nullable_to_non_nullable
                  as EarningsPeriodSummary,
        weekly: null == weekly
            ? _self.weekly
            : weekly // ignore: cast_nullable_to_non_nullable
                  as EarningsPeriodSummary,
        monthly: null == monthly
            ? _self.monthly
            : monthly // ignore: cast_nullable_to_non_nullable
                  as EarningsPeriodSummary,
      ),
    );
  }

  /// Create a copy of EarningsSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $EarningsPeriodSummaryCopyWith<$Res> get daily {
    return $EarningsPeriodSummaryCopyWith<$Res>(_self.daily, (value) {
      return _then(_self.copyWith(daily: value));
    });
  }

  /// Create a copy of EarningsSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $EarningsPeriodSummaryCopyWith<$Res> get weekly {
    return $EarningsPeriodSummaryCopyWith<$Res>(_self.weekly, (value) {
      return _then(_self.copyWith(weekly: value));
    });
  }

  /// Create a copy of EarningsSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $EarningsPeriodSummaryCopyWith<$Res> get monthly {
    return $EarningsPeriodSummaryCopyWith<$Res>(_self.monthly, (value) {
      return _then(_self.copyWith(monthly: value));
    });
  }
}

/// @nodoc

class _EarningsSummary extends EarningsSummary {
  const _EarningsSummary({
    required this.daily,
    required this.weekly,
    required this.monthly,
  }) : super._();

  @override
  final EarningsPeriodSummary daily;
  @override
  final EarningsPeriodSummary weekly;
  @override
  final EarningsPeriodSummary monthly;

  /// Create a copy of EarningsSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$EarningsSummaryCopyWith<_EarningsSummary> get copyWith =>
      __$EarningsSummaryCopyWithImpl<_EarningsSummary>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _EarningsSummary &&
            (identical(other.daily, daily) || other.daily == daily) &&
            (identical(other.weekly, weekly) || other.weekly == weekly) &&
            (identical(other.monthly, monthly) || other.monthly == monthly));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, daily, weekly, monthly);
  }

  @override
  String toString() {
    return 'EarningsSummary(daily: $daily, weekly: $weekly, monthly: $monthly)';
  }
}

/// @nodoc
abstract mixin class _$EarningsSummaryCopyWith<$Res>
    implements $EarningsSummaryCopyWith<$Res> {
  factory _$EarningsSummaryCopyWith(
    _EarningsSummary value,
    $Res Function(_EarningsSummary) _then,
  ) = __$EarningsSummaryCopyWithImpl;
  @override
  @useResult
  $Res call({
    EarningsPeriodSummary daily,
    EarningsPeriodSummary weekly,
    EarningsPeriodSummary monthly,
  });

  @override
  $EarningsPeriodSummaryCopyWith<$Res> get daily;
  @override
  $EarningsPeriodSummaryCopyWith<$Res> get weekly;
  @override
  $EarningsPeriodSummaryCopyWith<$Res> get monthly;
}

/// @nodoc
class __$EarningsSummaryCopyWithImpl<$Res>
    implements _$EarningsSummaryCopyWith<$Res> {
  __$EarningsSummaryCopyWithImpl(this._self, this._then);

  final _EarningsSummary _self;
  final $Res Function(_EarningsSummary) _then;

  /// Create a copy of EarningsSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? daily = null,
    Object? weekly = null,
    Object? monthly = null,
  }) {
    return _then(
      _EarningsSummary(
        daily: null == daily
            ? _self.daily
            : daily // ignore: cast_nullable_to_non_nullable
                  as EarningsPeriodSummary,
        weekly: null == weekly
            ? _self.weekly
            : weekly // ignore: cast_nullable_to_non_nullable
                  as EarningsPeriodSummary,
        monthly: null == monthly
            ? _self.monthly
            : monthly // ignore: cast_nullable_to_non_nullable
                  as EarningsPeriodSummary,
      ),
    );
  }

  /// Create a copy of EarningsSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $EarningsPeriodSummaryCopyWith<$Res> get daily {
    return $EarningsPeriodSummaryCopyWith<$Res>(_self.daily, (value) {
      return _then(_self.copyWith(daily: value));
    });
  }

  /// Create a copy of EarningsSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $EarningsPeriodSummaryCopyWith<$Res> get weekly {
    return $EarningsPeriodSummaryCopyWith<$Res>(_self.weekly, (value) {
      return _then(_self.copyWith(weekly: value));
    });
  }

  /// Create a copy of EarningsSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $EarningsPeriodSummaryCopyWith<$Res> get monthly {
    return $EarningsPeriodSummaryCopyWith<$Res>(_self.monthly, (value) {
      return _then(_self.copyWith(monthly: value));
    });
  }
}

/// @nodoc
mixin _$EarningsPeriodSummary {
  double get total;
  int get tripsCount;
  List<EarnDayBucket> get days;

  /// Create a copy of EarningsPeriodSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $EarningsPeriodSummaryCopyWith<EarningsPeriodSummary> get copyWith =>
      _$EarningsPeriodSummaryCopyWithImpl<EarningsPeriodSummary>(
        this as EarningsPeriodSummary,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as EarningsPeriodSummary;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is EarningsPeriodSummary &&
            (identical(other.total, _this.total) ||
                other.total == _this.total) &&
            (identical(other.tripsCount, _this.tripsCount) ||
                other.tripsCount == _this.tripsCount) &&
            const DeepCollectionEquality().equals(other.days, _this.days));
  }

  @override
  int get hashCode {
    final _this = this as EarningsPeriodSummary;
    return Object.hash(
      runtimeType,
      _this.total,
      _this.tripsCount,
      const DeepCollectionEquality().hash(_this.days),
    );
  }

  @override
  String toString() {
    final _this = this as EarningsPeriodSummary;
    return 'EarningsPeriodSummary(total: ${_this.total}, tripsCount: ${_this.tripsCount}, days: ${_this.days})';
  }
}

/// @nodoc
abstract mixin class $EarningsPeriodSummaryCopyWith<$Res> {
  factory $EarningsPeriodSummaryCopyWith(
    EarningsPeriodSummary value,
    $Res Function(EarningsPeriodSummary) _then,
  ) = _$EarningsPeriodSummaryCopyWithImpl;
  @useResult
  $Res call({double total, int tripsCount, List<EarnDayBucket> days});
}

/// @nodoc
class _$EarningsPeriodSummaryCopyWithImpl<$Res>
    implements $EarningsPeriodSummaryCopyWith<$Res> {
  _$EarningsPeriodSummaryCopyWithImpl(this._self, this._then);

  final EarningsPeriodSummary _self;
  final $Res Function(EarningsPeriodSummary) _then;

  /// Create a copy of EarningsPeriodSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? total = null,
    Object? tripsCount = null,
    Object? days = null,
  }) {
    return _then(
      EarningsPeriodSummary(
        total: null == total
            ? _self.total
            : total // ignore: cast_nullable_to_non_nullable
                  as double,
        tripsCount: null == tripsCount
            ? _self.tripsCount
            : tripsCount // ignore: cast_nullable_to_non_nullable
                  as int,
        days: null == days
            ? _self.days
            : days // ignore: cast_nullable_to_non_nullable
                  as List<EarnDayBucket>,
      ),
    );
  }
}

/// @nodoc

class _EarningsPeriodSummary implements EarningsPeriodSummary {
  const _EarningsPeriodSummary({
    required this.total,
    required this.tripsCount,
    required List<EarnDayBucket> days,
  }) : _days = days;

  @override
  final double total;
  @override
  final int tripsCount;
  final List<EarnDayBucket> _days;
  @override
  List<EarnDayBucket> get days {
    if (_days is EqualUnmodifiableListView) return _days;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_days);
  }

  /// Create a copy of EarningsPeriodSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$EarningsPeriodSummaryCopyWith<_EarningsPeriodSummary> get copyWith =>
      __$EarningsPeriodSummaryCopyWithImpl<_EarningsPeriodSummary>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _EarningsPeriodSummary &&
            (identical(other.total, total) || other.total == total) &&
            (identical(other.tripsCount, tripsCount) ||
                other.tripsCount == tripsCount) &&
            const DeepCollectionEquality().equals(other.days, _days));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      total,
      tripsCount,
      const DeepCollectionEquality().hash(_days),
    );
  }

  @override
  String toString() {
    return 'EarningsPeriodSummary(total: $total, tripsCount: $tripsCount, days: $days)';
  }
}

/// @nodoc
abstract mixin class _$EarningsPeriodSummaryCopyWith<$Res>
    implements $EarningsPeriodSummaryCopyWith<$Res> {
  factory _$EarningsPeriodSummaryCopyWith(
    _EarningsPeriodSummary value,
    $Res Function(_EarningsPeriodSummary) _then,
  ) = __$EarningsPeriodSummaryCopyWithImpl;
  @override
  @useResult
  $Res call({double total, int tripsCount, List<EarnDayBucket> days});
}

/// @nodoc
class __$EarningsPeriodSummaryCopyWithImpl<$Res>
    implements _$EarningsPeriodSummaryCopyWith<$Res> {
  __$EarningsPeriodSummaryCopyWithImpl(this._self, this._then);

  final _EarningsPeriodSummary _self;
  final $Res Function(_EarningsPeriodSummary) _then;

  /// Create a copy of EarningsPeriodSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? total = null,
    Object? tripsCount = null,
    Object? days = null,
  }) {
    return _then(
      _EarningsPeriodSummary(
        total: null == total
            ? _self.total
            : total // ignore: cast_nullable_to_non_nullable
                  as double,
        tripsCount: null == tripsCount
            ? _self.tripsCount
            : tripsCount // ignore: cast_nullable_to_non_nullable
                  as int,
        days: null == days
            ? _self._days
            : days // ignore: cast_nullable_to_non_nullable
                  as List<EarnDayBucket>,
      ),
    );
  }
}

/// @nodoc
mixin _$EarnDayBucket {
  String get day;
  double get amount;
  bool get isCurrent;
  DateTime? get startDate;
  int get tripsCount;

  /// Create a copy of EarnDayBucket
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $EarnDayBucketCopyWith<EarnDayBucket> get copyWith =>
      _$EarnDayBucketCopyWithImpl<EarnDayBucket>(
        this as EarnDayBucket,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as EarnDayBucket;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is EarnDayBucket &&
            (identical(other.day, _this.day) || other.day == _this.day) &&
            (identical(other.amount, _this.amount) ||
                other.amount == _this.amount) &&
            (identical(other.isCurrent, _this.isCurrent) ||
                other.isCurrent == _this.isCurrent) &&
            (identical(other.startDate, _this.startDate) ||
                other.startDate == _this.startDate) &&
            (identical(other.tripsCount, _this.tripsCount) ||
                other.tripsCount == _this.tripsCount));
  }

  @override
  int get hashCode {
    final _this = this as EarnDayBucket;
    return Object.hash(
      runtimeType,
      _this.day,
      _this.amount,
      _this.isCurrent,
      _this.startDate,
      _this.tripsCount,
    );
  }

  @override
  String toString() {
    final _this = this as EarnDayBucket;
    return 'EarnDayBucket(day: ${_this.day}, amount: ${_this.amount}, isCurrent: ${_this.isCurrent}, startDate: ${_this.startDate}, tripsCount: ${_this.tripsCount})';
  }
}

/// @nodoc
abstract mixin class $EarnDayBucketCopyWith<$Res> {
  factory $EarnDayBucketCopyWith(
    EarnDayBucket value,
    $Res Function(EarnDayBucket) _then,
  ) = _$EarnDayBucketCopyWithImpl;
  @useResult
  $Res call({
    String day,
    double amount,
    bool isCurrent,
    DateTime? startDate,
    int tripsCount,
  });
}

/// @nodoc
class _$EarnDayBucketCopyWithImpl<$Res>
    implements $EarnDayBucketCopyWith<$Res> {
  _$EarnDayBucketCopyWithImpl(this._self, this._then);

  final EarnDayBucket _self;
  final $Res Function(EarnDayBucket) _then;

  /// Create a copy of EarnDayBucket
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? day = null,
    Object? amount = null,
    Object? isCurrent = null,
    Object? startDate = freezed,
    Object? tripsCount = null,
  }) {
    return _then(
      EarnDayBucket(
        day: null == day
            ? _self.day
            : day // ignore: cast_nullable_to_non_nullable
                  as String,
        amount: null == amount
            ? _self.amount
            : amount // ignore: cast_nullable_to_non_nullable
                  as double,
        isCurrent: null == isCurrent
            ? _self.isCurrent
            : isCurrent // ignore: cast_nullable_to_non_nullable
                  as bool,
        startDate: freezed == startDate
            ? _self.startDate
            : startDate // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        tripsCount: null == tripsCount
            ? _self.tripsCount
            : tripsCount // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class _EarnDayBucket implements EarnDayBucket {
  const _EarnDayBucket({
    required this.day,
    required this.amount,
    this.isCurrent = false,
    this.startDate,
    this.tripsCount = 0,
  });

  @override
  final String day;
  @override
  final double amount;
  @override
  @JsonKey()
  final bool isCurrent;
  @override
  final DateTime? startDate;
  @override
  @JsonKey()
  final int tripsCount;

  /// Create a copy of EarnDayBucket
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$EarnDayBucketCopyWith<_EarnDayBucket> get copyWith =>
      __$EarnDayBucketCopyWithImpl<_EarnDayBucket>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _EarnDayBucket &&
            (identical(other.day, day) || other.day == day) &&
            (identical(other.amount, amount) || other.amount == amount) &&
            (identical(other.isCurrent, isCurrent) ||
                other.isCurrent == isCurrent) &&
            (identical(other.startDate, startDate) ||
                other.startDate == startDate) &&
            (identical(other.tripsCount, tripsCount) ||
                other.tripsCount == tripsCount));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      day,
      amount,
      isCurrent,
      startDate,
      tripsCount,
    );
  }

  @override
  String toString() {
    return 'EarnDayBucket(day: $day, amount: $amount, isCurrent: $isCurrent, startDate: $startDate, tripsCount: $tripsCount)';
  }
}

/// @nodoc
abstract mixin class _$EarnDayBucketCopyWith<$Res>
    implements $EarnDayBucketCopyWith<$Res> {
  factory _$EarnDayBucketCopyWith(
    _EarnDayBucket value,
    $Res Function(_EarnDayBucket) _then,
  ) = __$EarnDayBucketCopyWithImpl;
  @override
  @useResult
  $Res call({
    String day,
    double amount,
    bool isCurrent,
    DateTime? startDate,
    int tripsCount,
  });
}

/// @nodoc
class __$EarnDayBucketCopyWithImpl<$Res>
    implements _$EarnDayBucketCopyWith<$Res> {
  __$EarnDayBucketCopyWithImpl(this._self, this._then);

  final _EarnDayBucket _self;
  final $Res Function(_EarnDayBucket) _then;

  /// Create a copy of EarnDayBucket
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? day = null,
    Object? amount = null,
    Object? isCurrent = null,
    Object? startDate = freezed,
    Object? tripsCount = null,
  }) {
    return _then(
      _EarnDayBucket(
        day: null == day
            ? _self.day
            : day // ignore: cast_nullable_to_non_nullable
                  as String,
        amount: null == amount
            ? _self.amount
            : amount // ignore: cast_nullable_to_non_nullable
                  as double,
        isCurrent: null == isCurrent
            ? _self.isCurrent
            : isCurrent // ignore: cast_nullable_to_non_nullable
                  as bool,
        startDate: freezed == startDate
            ? _self.startDate
            : startDate // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        tripsCount: null == tripsCount
            ? _self.tripsCount
            : tripsCount // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}
