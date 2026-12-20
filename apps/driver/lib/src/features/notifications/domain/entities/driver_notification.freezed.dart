// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'driver_notification.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DriverNotification {
  int get id;
  String get title;
  String get body;
  bool get isRead;
  String get type;
  DateTime? get createdAt;

  /// Create a copy of DriverNotification
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DriverNotificationCopyWith<DriverNotification> get copyWith =>
      _$DriverNotificationCopyWithImpl<DriverNotification>(
        this as DriverNotification,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as DriverNotification;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is DriverNotification &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.title, _this.title) ||
                other.title == _this.title) &&
            (identical(other.body, _this.body) || other.body == _this.body) &&
            (identical(other.isRead, _this.isRead) ||
                other.isRead == _this.isRead) &&
            (identical(other.type, _this.type) || other.type == _this.type) &&
            (identical(other.createdAt, _this.createdAt) ||
                other.createdAt == _this.createdAt));
  }

  @override
  int get hashCode {
    final _this = this as DriverNotification;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.title,
      _this.body,
      _this.isRead,
      _this.type,
      _this.createdAt,
    );
  }

  @override
  String toString() {
    final _this = this as DriverNotification;
    return 'DriverNotification(id: ${_this.id}, title: ${_this.title}, body: ${_this.body}, isRead: ${_this.isRead}, type: ${_this.type}, createdAt: ${_this.createdAt})';
  }
}

/// @nodoc
abstract mixin class $DriverNotificationCopyWith<$Res> {
  factory $DriverNotificationCopyWith(
    DriverNotification value,
    $Res Function(DriverNotification) _then,
  ) = _$DriverNotificationCopyWithImpl;
  @useResult
  $Res call({
    int id,
    String title,
    String body,
    bool isRead,
    String type,
    DateTime? createdAt,
  });
}

/// @nodoc
class _$DriverNotificationCopyWithImpl<$Res>
    implements $DriverNotificationCopyWith<$Res> {
  _$DriverNotificationCopyWithImpl(this._self, this._then);

  final DriverNotification _self;
  final $Res Function(DriverNotification) _then;

  /// Create a copy of DriverNotification
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? title = null,
    Object? body = null,
    Object? isRead = null,
    Object? type = null,
    Object? createdAt = freezed,
  }) {
    return _then(
      DriverNotification(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        title: null == title
            ? _self.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        body: null == body
            ? _self.body
            : body // ignore: cast_nullable_to_non_nullable
                  as String,
        isRead: null == isRead
            ? _self.isRead
            : isRead // ignore: cast_nullable_to_non_nullable
                  as bool,
        type: null == type
            ? _self.type
            : type // ignore: cast_nullable_to_non_nullable
                  as String,
        createdAt: freezed == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc

class _DriverNotification extends DriverNotification {
  const _DriverNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.isRead,
    this.type = '',
    this.createdAt,
  }) : super._();

  @override
  final int id;
  @override
  final String title;
  @override
  final String body;
  @override
  final bool isRead;
  @override
  @JsonKey()
  final String type;
  @override
  final DateTime? createdAt;

  /// Create a copy of DriverNotification
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$DriverNotificationCopyWith<_DriverNotification> get copyWith =>
      __$DriverNotificationCopyWithImpl<_DriverNotification>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _DriverNotification &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.body, body) || other.body == body) &&
            (identical(other.isRead, isRead) || other.isRead == isRead) &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, id, title, body, isRead, type, createdAt);
  }

  @override
  String toString() {
    return 'DriverNotification(id: $id, title: $title, body: $body, isRead: $isRead, type: $type, createdAt: $createdAt)';
  }
}

/// @nodoc
abstract mixin class _$DriverNotificationCopyWith<$Res>
    implements $DriverNotificationCopyWith<$Res> {
  factory _$DriverNotificationCopyWith(
    _DriverNotification value,
    $Res Function(_DriverNotification) _then,
  ) = __$DriverNotificationCopyWithImpl;
  @override
  @useResult
  $Res call({
    int id,
    String title,
    String body,
    bool isRead,
    String type,
    DateTime? createdAt,
  });
}

/// @nodoc
class __$DriverNotificationCopyWithImpl<$Res>
    implements _$DriverNotificationCopyWith<$Res> {
  __$DriverNotificationCopyWithImpl(this._self, this._then);

  final _DriverNotification _self;
  final $Res Function(_DriverNotification) _then;

  /// Create a copy of DriverNotification
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? title = null,
    Object? body = null,
    Object? isRead = null,
    Object? type = null,
    Object? createdAt = freezed,
  }) {
    return _then(
      _DriverNotification(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        title: null == title
            ? _self.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        body: null == body
            ? _self.body
            : body // ignore: cast_nullable_to_non_nullable
                  as String,
        isRead: null == isRead
            ? _self.isRead
            : isRead // ignore: cast_nullable_to_non_nullable
                  as bool,
        type: null == type
            ? _self.type
            : type // ignore: cast_nullable_to_non_nullable
                  as String,
        createdAt: freezed == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}
