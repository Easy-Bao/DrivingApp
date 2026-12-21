// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'lost_item_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$LostItemRequest {
  int get id;
  String get description;
  String get pickupName;
  String get dropoffName;
  DateTime? get completedAt;
  DateTime? get createdAt;

  /// Create a copy of LostItemRequest
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $LostItemRequestCopyWith<LostItemRequest> get copyWith =>
      _$LostItemRequestCopyWithImpl<LostItemRequest>(
        this as LostItemRequest,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as LostItemRequest;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is LostItemRequest &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.description, _this.description) ||
                other.description == _this.description) &&
            (identical(other.pickupName, _this.pickupName) ||
                other.pickupName == _this.pickupName) &&
            (identical(other.dropoffName, _this.dropoffName) ||
                other.dropoffName == _this.dropoffName) &&
            (identical(other.completedAt, _this.completedAt) ||
                other.completedAt == _this.completedAt) &&
            (identical(other.createdAt, _this.createdAt) ||
                other.createdAt == _this.createdAt));
  }

  @override
  int get hashCode {
    final _this = this as LostItemRequest;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.description,
      _this.pickupName,
      _this.dropoffName,
      _this.completedAt,
      _this.createdAt,
    );
  }

  @override
  String toString() {
    final _this = this as LostItemRequest;
    return 'LostItemRequest(id: ${_this.id}, description: ${_this.description}, pickupName: ${_this.pickupName}, dropoffName: ${_this.dropoffName}, completedAt: ${_this.completedAt}, createdAt: ${_this.createdAt})';
  }
}

/// @nodoc
abstract mixin class $LostItemRequestCopyWith<$Res> {
  factory $LostItemRequestCopyWith(
    LostItemRequest value,
    $Res Function(LostItemRequest) _then,
  ) = _$LostItemRequestCopyWithImpl;
  @useResult
  $Res call({
    int id,
    String description,
    String pickupName,
    String dropoffName,
    DateTime? completedAt,
    DateTime? createdAt,
  });
}

/// @nodoc
class _$LostItemRequestCopyWithImpl<$Res>
    implements $LostItemRequestCopyWith<$Res> {
  _$LostItemRequestCopyWithImpl(this._self, this._then);

  final LostItemRequest _self;
  final $Res Function(LostItemRequest) _then;

  /// Create a copy of LostItemRequest
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? description = null,
    Object? pickupName = null,
    Object? dropoffName = null,
    Object? completedAt = freezed,
    Object? createdAt = freezed,
  }) {
    return _then(
      LostItemRequest(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        description: null == description
            ? _self.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String,
        pickupName: null == pickupName
            ? _self.pickupName
            : pickupName // ignore: cast_nullable_to_non_nullable
                  as String,
        dropoffName: null == dropoffName
            ? _self.dropoffName
            : dropoffName // ignore: cast_nullable_to_non_nullable
                  as String,
        completedAt: freezed == completedAt
            ? _self.completedAt
            : completedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        createdAt: freezed == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc

class _LostItemRequest implements LostItemRequest {
  const _LostItemRequest({
    required this.id,
    required this.description,
    this.pickupName = '',
    this.dropoffName = '',
    this.completedAt,
    this.createdAt,
  });

  @override
  final int id;
  @override
  final String description;
  @override
  @JsonKey()
  final String pickupName;
  @override
  @JsonKey()
  final String dropoffName;
  @override
  final DateTime? completedAt;
  @override
  final DateTime? createdAt;

  /// Create a copy of LostItemRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$LostItemRequestCopyWith<_LostItemRequest> get copyWith =>
      __$LostItemRequestCopyWithImpl<_LostItemRequest>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _LostItemRequest &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.pickupName, pickupName) ||
                other.pickupName == pickupName) &&
            (identical(other.dropoffName, dropoffName) ||
                other.dropoffName == dropoffName) &&
            (identical(other.completedAt, completedAt) ||
                other.completedAt == completedAt) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      id,
      description,
      pickupName,
      dropoffName,
      completedAt,
      createdAt,
    );
  }

  @override
  String toString() {
    return 'LostItemRequest(id: $id, description: $description, pickupName: $pickupName, dropoffName: $dropoffName, completedAt: $completedAt, createdAt: $createdAt)';
  }
}

/// @nodoc
abstract mixin class _$LostItemRequestCopyWith<$Res>
    implements $LostItemRequestCopyWith<$Res> {
  factory _$LostItemRequestCopyWith(
    _LostItemRequest value,
    $Res Function(_LostItemRequest) _then,
  ) = __$LostItemRequestCopyWithImpl;
  @override
  @useResult
  $Res call({
    int id,
    String description,
    String pickupName,
    String dropoffName,
    DateTime? completedAt,
    DateTime? createdAt,
  });
}

/// @nodoc
class __$LostItemRequestCopyWithImpl<$Res>
    implements _$LostItemRequestCopyWith<$Res> {
  __$LostItemRequestCopyWithImpl(this._self, this._then);

  final _LostItemRequest _self;
  final $Res Function(_LostItemRequest) _then;

  /// Create a copy of LostItemRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? description = null,
    Object? pickupName = null,
    Object? dropoffName = null,
    Object? completedAt = freezed,
    Object? createdAt = freezed,
  }) {
    return _then(
      _LostItemRequest(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        description: null == description
            ? _self.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String,
        pickupName: null == pickupName
            ? _self.pickupName
            : pickupName // ignore: cast_nullable_to_non_nullable
                  as String,
        dropoffName: null == dropoffName
            ? _self.dropoffName
            : dropoffName // ignore: cast_nullable_to_non_nullable
                  as String,
        completedAt: freezed == completedAt
            ? _self.completedAt
            : completedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        createdAt: freezed == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}
