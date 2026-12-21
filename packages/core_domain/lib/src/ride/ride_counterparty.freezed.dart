// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ride_counterparty.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RideCounterparty {
  @JsonKey(readValue: _readUserId, fromJson: readTrimmedString)
  String get userId;
  @JsonKey(fromJson: readTrimmedString)
  String get name;
  @JsonKey(fromJson: readTrimmedString)
  String get phone;
  @JsonKey(name: 'contact_allowed', fromJson: readIsTrue)
  bool get contactAllowed;

  /// Create a copy of RideCounterparty
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $RideCounterpartyCopyWith<RideCounterparty> get copyWith =>
      _$RideCounterpartyCopyWithImpl<RideCounterparty>(
        this as RideCounterparty,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as RideCounterparty;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is RideCounterparty &&
            (identical(other.userId, _this.userId) ||
                other.userId == _this.userId) &&
            (identical(other.name, _this.name) || other.name == _this.name) &&
            (identical(other.phone, _this.phone) ||
                other.phone == _this.phone) &&
            (identical(other.contactAllowed, _this.contactAllowed) ||
                other.contactAllowed == _this.contactAllowed));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as RideCounterparty;
    return Object.hash(
      runtimeType,
      _this.userId,
      _this.name,
      _this.phone,
      _this.contactAllowed,
    );
  }

  @override
  String toString() {
    final _this = this as RideCounterparty;
    return 'RideCounterparty(userId: ${_this.userId}, name: ${_this.name}, phone: ${_this.phone}, contactAllowed: ${_this.contactAllowed})';
  }
}

/// @nodoc
abstract mixin class $RideCounterpartyCopyWith<$Res> {
  factory $RideCounterpartyCopyWith(
    RideCounterparty value,
    $Res Function(RideCounterparty) _then,
  ) = _$RideCounterpartyCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(readValue: _readUserId, fromJson: readTrimmedString) String userId,
    @JsonKey(fromJson: readTrimmedString) String name,
    @JsonKey(fromJson: readTrimmedString) String phone,
    @JsonKey(name: 'contact_allowed', fromJson: readIsTrue) bool contactAllowed,
  });
}

/// @nodoc
class _$RideCounterpartyCopyWithImpl<$Res>
    implements $RideCounterpartyCopyWith<$Res> {
  _$RideCounterpartyCopyWithImpl(this._self, this._then);

  final RideCounterparty _self;
  final $Res Function(RideCounterparty) _then;

  /// Create a copy of RideCounterparty
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? userId = null,
    Object? name = null,
    Object? phone = null,
    Object? contactAllowed = null,
  }) {
    return _then(
      RideCounterparty(
        userId: null == userId
            ? _self.userId
            : userId // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        phone: null == phone
            ? _self.phone
            : phone // ignore: cast_nullable_to_non_nullable
                  as String,
        contactAllowed: null == contactAllowed
            ? _self.contactAllowed
            : contactAllowed // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable(createToJson: false)
class _RideCounterparty implements RideCounterparty {
  const _RideCounterparty({
    @JsonKey(readValue: _readUserId, fromJson: readTrimmedString)
    required this.userId,
    @JsonKey(fromJson: readTrimmedString) required this.name,
    @JsonKey(fromJson: readTrimmedString) required this.phone,
    @JsonKey(name: 'contact_allowed', fromJson: readIsTrue)
    required this.contactAllowed,
  });
  factory _RideCounterparty.fromJson(Map<String, dynamic> json) =>
      _$RideCounterpartyFromJson(json);

  @override
  @JsonKey(readValue: _readUserId, fromJson: readTrimmedString)
  final String userId;
  @override
  @JsonKey(fromJson: readTrimmedString)
  final String name;
  @override
  @JsonKey(fromJson: readTrimmedString)
  final String phone;
  @override
  @JsonKey(name: 'contact_allowed', fromJson: readIsTrue)
  final bool contactAllowed;

  /// Create a copy of RideCounterparty
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$RideCounterpartyCopyWith<_RideCounterparty> get copyWith =>
      __$RideCounterpartyCopyWithImpl<_RideCounterparty>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _RideCounterparty &&
            (identical(other.userId, userId) || other.userId == userId) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.phone, phone) || other.phone == phone) &&
            (identical(other.contactAllowed, contactAllowed) ||
                other.contactAllowed == contactAllowed));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, userId, name, phone, contactAllowed);
  }

  @override
  String toString() {
    return 'RideCounterparty(userId: $userId, name: $name, phone: $phone, contactAllowed: $contactAllowed)';
  }
}

/// @nodoc
abstract mixin class _$RideCounterpartyCopyWith<$Res>
    implements $RideCounterpartyCopyWith<$Res> {
  factory _$RideCounterpartyCopyWith(
    _RideCounterparty value,
    $Res Function(_RideCounterparty) _then,
  ) = __$RideCounterpartyCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(readValue: _readUserId, fromJson: readTrimmedString) String userId,
    @JsonKey(fromJson: readTrimmedString) String name,
    @JsonKey(fromJson: readTrimmedString) String phone,
    @JsonKey(name: 'contact_allowed', fromJson: readIsTrue) bool contactAllowed,
  });
}

/// @nodoc
class __$RideCounterpartyCopyWithImpl<$Res>
    implements _$RideCounterpartyCopyWith<$Res> {
  __$RideCounterpartyCopyWithImpl(this._self, this._then);

  final _RideCounterparty _self;
  final $Res Function(_RideCounterparty) _then;

  /// Create a copy of RideCounterparty
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? userId = null,
    Object? name = null,
    Object? phone = null,
    Object? contactAllowed = null,
  }) {
    return _then(
      _RideCounterparty(
        userId: null == userId
            ? _self.userId
            : userId // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        phone: null == phone
            ? _self.phone
            : phone // ignore: cast_nullable_to_non_nullable
                  as String,
        contactAllowed: null == contactAllowed
            ? _self.contactAllowed
            : contactAllowed // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}
