// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'driver_review.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DriverReview {
  @JsonKey(readValue: _readPassengerName)
  String get passengerName;
  @JsonKey(readValue: _readComment)
  String get comment;
  @JsonKey(readValue: _readRating)
  double get rating;
  @JsonKey(readValue: _readCreatedAt)
  DateTime? get createdAt;

  /// Create a copy of DriverReview
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DriverReviewCopyWith<DriverReview> get copyWith =>
      _$DriverReviewCopyWithImpl<DriverReview>(
        this as DriverReview,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as DriverReview;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is DriverReview &&
            (identical(other.passengerName, _this.passengerName) ||
                other.passengerName == _this.passengerName) &&
            (identical(other.comment, _this.comment) ||
                other.comment == _this.comment) &&
            (identical(other.rating, _this.rating) ||
                other.rating == _this.rating) &&
            (identical(other.createdAt, _this.createdAt) ||
                other.createdAt == _this.createdAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as DriverReview;
    return Object.hash(
      runtimeType,
      _this.passengerName,
      _this.comment,
      _this.rating,
      _this.createdAt,
    );
  }

  @override
  String toString() {
    final _this = this as DriverReview;
    return 'DriverReview(passengerName: ${_this.passengerName}, comment: ${_this.comment}, rating: ${_this.rating}, createdAt: ${_this.createdAt})';
  }
}

/// @nodoc
abstract mixin class $DriverReviewCopyWith<$Res> {
  factory $DriverReviewCopyWith(
    DriverReview value,
    $Res Function(DriverReview) _then,
  ) = _$DriverReviewCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(readValue: _readPassengerName) String passengerName,
    @JsonKey(readValue: _readComment) String comment,
    @JsonKey(readValue: _readRating) double rating,
    @JsonKey(readValue: _readCreatedAt) DateTime? createdAt,
  });
}

/// @nodoc
class _$DriverReviewCopyWithImpl<$Res> implements $DriverReviewCopyWith<$Res> {
  _$DriverReviewCopyWithImpl(this._self, this._then);

  final DriverReview _self;
  final $Res Function(DriverReview) _then;

  /// Create a copy of DriverReview
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? passengerName = null,
    Object? comment = null,
    Object? rating = null,
    Object? createdAt = freezed,
  }) {
    return _then(
      DriverReview(
        passengerName: null == passengerName
            ? _self.passengerName
            : passengerName // ignore: cast_nullable_to_non_nullable
                  as String,
        comment: null == comment
            ? _self.comment
            : comment // ignore: cast_nullable_to_non_nullable
                  as String,
        rating: null == rating
            ? _self.rating
            : rating // ignore: cast_nullable_to_non_nullable
                  as double,
        createdAt: freezed == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable(createToJson: false)
class _DriverReview extends DriverReview {
  const _DriverReview({
    @JsonKey(readValue: _readPassengerName) this.passengerName = 'Passenger',
    @JsonKey(readValue: _readComment) this.comment = '',
    @JsonKey(readValue: _readRating) this.rating = 0,
    @JsonKey(readValue: _readCreatedAt) this.createdAt,
  }) : super._();
  factory _DriverReview.fromJson(Map<String, dynamic> json) =>
      _$DriverReviewFromJson(json);

  @override
  @JsonKey(readValue: _readPassengerName)
  final String passengerName;
  @override
  @JsonKey(readValue: _readComment)
  final String comment;
  @override
  @JsonKey(readValue: _readRating)
  final double rating;
  @override
  @JsonKey(readValue: _readCreatedAt)
  final DateTime? createdAt;

  /// Create a copy of DriverReview
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$DriverReviewCopyWith<_DriverReview> get copyWith =>
      __$DriverReviewCopyWithImpl<_DriverReview>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _DriverReview &&
            (identical(other.passengerName, passengerName) ||
                other.passengerName == passengerName) &&
            (identical(other.comment, comment) || other.comment == comment) &&
            (identical(other.rating, rating) || other.rating == rating) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, passengerName, comment, rating, createdAt);
  }

  @override
  String toString() {
    return 'DriverReview(passengerName: $passengerName, comment: $comment, rating: $rating, createdAt: $createdAt)';
  }
}

/// @nodoc
abstract mixin class _$DriverReviewCopyWith<$Res>
    implements $DriverReviewCopyWith<$Res> {
  factory _$DriverReviewCopyWith(
    _DriverReview value,
    $Res Function(_DriverReview) _then,
  ) = __$DriverReviewCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(readValue: _readPassengerName) String passengerName,
    @JsonKey(readValue: _readComment) String comment,
    @JsonKey(readValue: _readRating) double rating,
    @JsonKey(readValue: _readCreatedAt) DateTime? createdAt,
  });
}

/// @nodoc
class __$DriverReviewCopyWithImpl<$Res>
    implements _$DriverReviewCopyWith<$Res> {
  __$DriverReviewCopyWithImpl(this._self, this._then);

  final _DriverReview _self;
  final $Res Function(_DriverReview) _then;

  /// Create a copy of DriverReview
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? passengerName = null,
    Object? comment = null,
    Object? rating = null,
    Object? createdAt = freezed,
  }) {
    return _then(
      _DriverReview(
        passengerName: null == passengerName
            ? _self.passengerName
            : passengerName // ignore: cast_nullable_to_non_nullable
                  as String,
        comment: null == comment
            ? _self.comment
            : comment // ignore: cast_nullable_to_non_nullable
                  as String,
        rating: null == rating
            ? _self.rating
            : rating // ignore: cast_nullable_to_non_nullable
                  as double,
        createdAt: freezed == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}
