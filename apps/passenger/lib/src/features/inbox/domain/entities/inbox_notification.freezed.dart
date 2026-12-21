// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'inbox_notification.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$InboxNotification {
  @JsonKey(fromJson: _text)
  String get id;
  @JsonKey(fromJson: _text)
  String get title;
  @JsonKey(readValue: _readMessage, fromJson: _text)
  String get message;
  @JsonKey(readValue: _readTimestamp, fromJson: _timestamp)
  DateTime get timestamp;
  @JsonKey(fromJson: _type)
  String get type;
  @JsonKey(readValue: _readIsRead, fromJson: _toBool)
  bool get isRead;
  @JsonKey(readValue: _readRoomId, fromJson: _nullableString)
  String? get roomId;
  @JsonKey(readValue: _readPeerId, fromJson: _nullableString)
  String? get peerId;
  @JsonKey(readValue: _readPeerName, fromJson: _nullableString)
  String? get peerName;
  @JsonKey(readValue: _readUserId, fromJson: _nullableString)
  String? get userId;

  /// Create a copy of InboxNotification
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $InboxNotificationCopyWith<InboxNotification> get copyWith =>
      _$InboxNotificationCopyWithImpl<InboxNotification>(
        this as InboxNotification,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as InboxNotification;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is InboxNotification &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.title, _this.title) ||
                other.title == _this.title) &&
            (identical(other.message, _this.message) ||
                other.message == _this.message) &&
            (identical(other.timestamp, _this.timestamp) ||
                other.timestamp == _this.timestamp) &&
            (identical(other.type, _this.type) || other.type == _this.type) &&
            (identical(other.isRead, _this.isRead) ||
                other.isRead == _this.isRead) &&
            (identical(other.roomId, _this.roomId) ||
                other.roomId == _this.roomId) &&
            (identical(other.peerId, _this.peerId) ||
                other.peerId == _this.peerId) &&
            (identical(other.peerName, _this.peerName) ||
                other.peerName == _this.peerName) &&
            (identical(other.userId, _this.userId) ||
                other.userId == _this.userId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as InboxNotification;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.title,
      _this.message,
      _this.timestamp,
      _this.type,
      _this.isRead,
      _this.roomId,
      _this.peerId,
      _this.peerName,
      _this.userId,
    );
  }

  @override
  String toString() {
    final _this = this as InboxNotification;
    return 'InboxNotification(id: ${_this.id}, title: ${_this.title}, message: ${_this.message}, timestamp: ${_this.timestamp}, type: ${_this.type}, isRead: ${_this.isRead}, roomId: ${_this.roomId}, peerId: ${_this.peerId}, peerName: ${_this.peerName}, userId: ${_this.userId})';
  }
}

/// @nodoc
abstract mixin class $InboxNotificationCopyWith<$Res> {
  factory $InboxNotificationCopyWith(
    InboxNotification value,
    $Res Function(InboxNotification) _then,
  ) = _$InboxNotificationCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(fromJson: _text) String id,
    @JsonKey(fromJson: _text) String title,
    @JsonKey(readValue: _readMessage, fromJson: _text) String message,
    @JsonKey(readValue: _readTimestamp, fromJson: _timestamp)
    DateTime timestamp,
    @JsonKey(fromJson: _type) String type,
    @JsonKey(readValue: _readIsRead, fromJson: _toBool) bool isRead,
    @JsonKey(readValue: _readRoomId, fromJson: _nullableString) String? roomId,
    @JsonKey(readValue: _readPeerId, fromJson: _nullableString) String? peerId,
    @JsonKey(readValue: _readPeerName, fromJson: _nullableString)
    String? peerName,
    @JsonKey(readValue: _readUserId, fromJson: _nullableString) String? userId,
  });
}

/// @nodoc
class _$InboxNotificationCopyWithImpl<$Res>
    implements $InboxNotificationCopyWith<$Res> {
  _$InboxNotificationCopyWithImpl(this._self, this._then);

  final InboxNotification _self;
  final $Res Function(InboxNotification) _then;

  /// Create a copy of InboxNotification
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? title = null,
    Object? message = null,
    Object? timestamp = null,
    Object? type = null,
    Object? isRead = null,
    Object? roomId = freezed,
    Object? peerId = freezed,
    Object? peerName = freezed,
    Object? userId = freezed,
  }) {
    return _then(
      InboxNotification(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        title: null == title
            ? _self.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        message: null == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
        timestamp: null == timestamp
            ? _self.timestamp
            : timestamp // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        type: null == type
            ? _self.type
            : type // ignore: cast_nullable_to_non_nullable
                  as String,
        isRead: null == isRead
            ? _self.isRead
            : isRead // ignore: cast_nullable_to_non_nullable
                  as bool,
        roomId: freezed == roomId
            ? _self.roomId
            : roomId // ignore: cast_nullable_to_non_nullable
                  as String?,
        peerId: freezed == peerId
            ? _self.peerId
            : peerId // ignore: cast_nullable_to_non_nullable
                  as String?,
        peerName: freezed == peerName
            ? _self.peerName
            : peerName // ignore: cast_nullable_to_non_nullable
                  as String?,
        userId: freezed == userId
            ? _self.userId
            : userId // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable(createToJson: false)
class _InboxNotification implements InboxNotification {
  const _InboxNotification({
    @JsonKey(fromJson: _text) required this.id,
    @JsonKey(fromJson: _text) required this.title,
    @JsonKey(readValue: _readMessage, fromJson: _text) required this.message,
    @JsonKey(readValue: _readTimestamp, fromJson: _timestamp)
    required this.timestamp,
    @JsonKey(fromJson: _type) required this.type,
    @JsonKey(readValue: _readIsRead, fromJson: _toBool) required this.isRead,
    @JsonKey(readValue: _readRoomId, fromJson: _nullableString) this.roomId,
    @JsonKey(readValue: _readPeerId, fromJson: _nullableString) this.peerId,
    @JsonKey(readValue: _readPeerName, fromJson: _nullableString) this.peerName,
    @JsonKey(readValue: _readUserId, fromJson: _nullableString) this.userId,
  });
  factory _InboxNotification.fromJson(Map<String, dynamic> json) =>
      _$InboxNotificationFromJson(json);

  @override
  @JsonKey(fromJson: _text)
  final String id;
  @override
  @JsonKey(fromJson: _text)
  final String title;
  @override
  @JsonKey(readValue: _readMessage, fromJson: _text)
  final String message;
  @override
  @JsonKey(readValue: _readTimestamp, fromJson: _timestamp)
  final DateTime timestamp;
  @override
  @JsonKey(fromJson: _type)
  final String type;
  @override
  @JsonKey(readValue: _readIsRead, fromJson: _toBool)
  final bool isRead;
  @override
  @JsonKey(readValue: _readRoomId, fromJson: _nullableString)
  final String? roomId;
  @override
  @JsonKey(readValue: _readPeerId, fromJson: _nullableString)
  final String? peerId;
  @override
  @JsonKey(readValue: _readPeerName, fromJson: _nullableString)
  final String? peerName;
  @override
  @JsonKey(readValue: _readUserId, fromJson: _nullableString)
  final String? userId;

  /// Create a copy of InboxNotification
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$InboxNotificationCopyWith<_InboxNotification> get copyWith =>
      __$InboxNotificationCopyWithImpl<_InboxNotification>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _InboxNotification &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.message, message) || other.message == message) &&
            (identical(other.timestamp, timestamp) ||
                other.timestamp == timestamp) &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.isRead, isRead) || other.isRead == isRead) &&
            (identical(other.roomId, roomId) || other.roomId == roomId) &&
            (identical(other.peerId, peerId) || other.peerId == peerId) &&
            (identical(other.peerName, peerName) ||
                other.peerName == peerName) &&
            (identical(other.userId, userId) || other.userId == userId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      id,
      title,
      message,
      timestamp,
      type,
      isRead,
      roomId,
      peerId,
      peerName,
      userId,
    );
  }

  @override
  String toString() {
    return 'InboxNotification(id: $id, title: $title, message: $message, timestamp: $timestamp, type: $type, isRead: $isRead, roomId: $roomId, peerId: $peerId, peerName: $peerName, userId: $userId)';
  }
}

/// @nodoc
abstract mixin class _$InboxNotificationCopyWith<$Res>
    implements $InboxNotificationCopyWith<$Res> {
  factory _$InboxNotificationCopyWith(
    _InboxNotification value,
    $Res Function(_InboxNotification) _then,
  ) = __$InboxNotificationCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(fromJson: _text) String id,
    @JsonKey(fromJson: _text) String title,
    @JsonKey(readValue: _readMessage, fromJson: _text) String message,
    @JsonKey(readValue: _readTimestamp, fromJson: _timestamp)
    DateTime timestamp,
    @JsonKey(fromJson: _type) String type,
    @JsonKey(readValue: _readIsRead, fromJson: _toBool) bool isRead,
    @JsonKey(readValue: _readRoomId, fromJson: _nullableString) String? roomId,
    @JsonKey(readValue: _readPeerId, fromJson: _nullableString) String? peerId,
    @JsonKey(readValue: _readPeerName, fromJson: _nullableString)
    String? peerName,
    @JsonKey(readValue: _readUserId, fromJson: _nullableString) String? userId,
  });
}

/// @nodoc
class __$InboxNotificationCopyWithImpl<$Res>
    implements _$InboxNotificationCopyWith<$Res> {
  __$InboxNotificationCopyWithImpl(this._self, this._then);

  final _InboxNotification _self;
  final $Res Function(_InboxNotification) _then;

  /// Create a copy of InboxNotification
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? title = null,
    Object? message = null,
    Object? timestamp = null,
    Object? type = null,
    Object? isRead = null,
    Object? roomId = freezed,
    Object? peerId = freezed,
    Object? peerName = freezed,
    Object? userId = freezed,
  }) {
    return _then(
      _InboxNotification(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        title: null == title
            ? _self.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        message: null == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
        timestamp: null == timestamp
            ? _self.timestamp
            : timestamp // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        type: null == type
            ? _self.type
            : type // ignore: cast_nullable_to_non_nullable
                  as String,
        isRead: null == isRead
            ? _self.isRead
            : isRead // ignore: cast_nullable_to_non_nullable
                  as bool,
        roomId: freezed == roomId
            ? _self.roomId
            : roomId // ignore: cast_nullable_to_non_nullable
                  as String?,
        peerId: freezed == peerId
            ? _self.peerId
            : peerId // ignore: cast_nullable_to_non_nullable
                  as String?,
        peerName: freezed == peerName
            ? _self.peerName
            : peerName // ignore: cast_nullable_to_non_nullable
                  as String?,
        userId: freezed == userId
            ? _self.userId
            : userId // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}
