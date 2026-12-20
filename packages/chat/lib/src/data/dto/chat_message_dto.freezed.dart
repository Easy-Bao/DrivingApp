// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'chat_message_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ChatMessageDto {
  @JsonKey(readValue: _readId, fromJson: _trimmedId)
  String get id;
  @JsonKey(readValue: _readImageReference)
  String get imageKey;
  @JsonKey(readValue: _readText, fromJson: _text)
  String get text;
  @JsonKey(readValue: _readSender, fromJson: _readSenderId)
  String get senderId;
  @JsonKey(readValue: _readCreatedAt, fromJson: _createdAt)
  DateTime get createdAt;
  @JsonKey(readValue: _readDeliveryStatus, fromJson: _deliveryStatus)
  ChatMessageDeliveryStatus get deliveryStatus;
  @JsonKey(name: 'client_message_id', fromJson: _clientMessageId)
  String get clientMessageId;

  /// Create a copy of ChatMessageDto
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ChatMessageDtoCopyWith<ChatMessageDto> get copyWith =>
      _$ChatMessageDtoCopyWithImpl<ChatMessageDto>(
        this as ChatMessageDto,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as ChatMessageDto;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ChatMessageDto &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.imageKey, _this.imageKey) ||
                other.imageKey == _this.imageKey) &&
            (identical(other.text, _this.text) || other.text == _this.text) &&
            (identical(other.senderId, _this.senderId) ||
                other.senderId == _this.senderId) &&
            (identical(other.createdAt, _this.createdAt) ||
                other.createdAt == _this.createdAt) &&
            (identical(other.deliveryStatus, _this.deliveryStatus) ||
                other.deliveryStatus == _this.deliveryStatus) &&
            (identical(other.clientMessageId, _this.clientMessageId) ||
                other.clientMessageId == _this.clientMessageId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as ChatMessageDto;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.imageKey,
      _this.text,
      _this.senderId,
      _this.createdAt,
      _this.deliveryStatus,
      _this.clientMessageId,
    );
  }

  @override
  String toString() {
    final _this = this as ChatMessageDto;
    return 'ChatMessageDto(id: ${_this.id}, imageKey: ${_this.imageKey}, text: ${_this.text}, senderId: ${_this.senderId}, createdAt: ${_this.createdAt}, deliveryStatus: ${_this.deliveryStatus}, clientMessageId: ${_this.clientMessageId})';
  }
}

/// @nodoc
abstract mixin class $ChatMessageDtoCopyWith<$Res> {
  factory $ChatMessageDtoCopyWith(
    ChatMessageDto value,
    $Res Function(ChatMessageDto) _then,
  ) = _$ChatMessageDtoCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(readValue: _readId, fromJson: _trimmedId) String id,
    @JsonKey(readValue: _readImageReference) String imageKey,
    @JsonKey(readValue: _readText, fromJson: _text) String text,
    @JsonKey(readValue: _readSender, fromJson: _readSenderId) String senderId,
    @JsonKey(readValue: _readCreatedAt, fromJson: _createdAt)
    DateTime createdAt,
    @JsonKey(readValue: _readDeliveryStatus, fromJson: _deliveryStatus)
    ChatMessageDeliveryStatus deliveryStatus,
    @JsonKey(name: 'client_message_id', fromJson: _clientMessageId)
    String clientMessageId,
  });
}

/// @nodoc
class _$ChatMessageDtoCopyWithImpl<$Res>
    implements $ChatMessageDtoCopyWith<$Res> {
  _$ChatMessageDtoCopyWithImpl(this._self, this._then);

  final ChatMessageDto _self;
  final $Res Function(ChatMessageDto) _then;

  /// Create a copy of ChatMessageDto
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? imageKey = null,
    Object? text = null,
    Object? senderId = null,
    Object? createdAt = null,
    Object? deliveryStatus = null,
    Object? clientMessageId = null,
  }) {
    return _then(
      ChatMessageDto(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        imageKey: null == imageKey
            ? _self.imageKey
            : imageKey // ignore: cast_nullable_to_non_nullable
                  as String,
        text: null == text
            ? _self.text
            : text // ignore: cast_nullable_to_non_nullable
                  as String,
        senderId: null == senderId
            ? _self.senderId
            : senderId // ignore: cast_nullable_to_non_nullable
                  as String,
        createdAt: null == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        deliveryStatus: null == deliveryStatus
            ? _self.deliveryStatus
            : deliveryStatus // ignore: cast_nullable_to_non_nullable
                  as ChatMessageDeliveryStatus,
        clientMessageId: null == clientMessageId
            ? _self.clientMessageId
            : clientMessageId // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable(createToJson: false)
class _ChatMessageDto extends ChatMessageDto {
  const _ChatMessageDto({
    @JsonKey(readValue: _readId, fromJson: _trimmedId) this.id = '',
    @JsonKey(readValue: _readImageReference) this.imageKey = '',
    @JsonKey(readValue: _readText, fromJson: _text) required this.text,
    @JsonKey(readValue: _readSender, fromJson: _readSenderId)
    required this.senderId,
    @JsonKey(readValue: _readCreatedAt, fromJson: _createdAt)
    required this.createdAt,
    @JsonKey(readValue: _readDeliveryStatus, fromJson: _deliveryStatus)
    this.deliveryStatus = ChatMessageDeliveryStatus.sent,
    @JsonKey(name: 'client_message_id', fromJson: _clientMessageId)
    this.clientMessageId = '',
  }) : super._();
  factory _ChatMessageDto.fromJson(Map<String, dynamic> json) =>
      _$ChatMessageDtoFromJson(json);

  @override
  @JsonKey(readValue: _readId, fromJson: _trimmedId)
  final String id;
  @override
  @JsonKey(readValue: _readImageReference)
  final String imageKey;
  @override
  @JsonKey(readValue: _readText, fromJson: _text)
  final String text;
  @override
  @JsonKey(readValue: _readSender, fromJson: _readSenderId)
  final String senderId;
  @override
  @JsonKey(readValue: _readCreatedAt, fromJson: _createdAt)
  final DateTime createdAt;
  @override
  @JsonKey(readValue: _readDeliveryStatus, fromJson: _deliveryStatus)
  final ChatMessageDeliveryStatus deliveryStatus;
  @override
  @JsonKey(name: 'client_message_id', fromJson: _clientMessageId)
  final String clientMessageId;

  /// Create a copy of ChatMessageDto
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ChatMessageDtoCopyWith<_ChatMessageDto> get copyWith =>
      __$ChatMessageDtoCopyWithImpl<_ChatMessageDto>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ChatMessageDto &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.imageKey, imageKey) ||
                other.imageKey == imageKey) &&
            (identical(other.text, text) || other.text == text) &&
            (identical(other.senderId, senderId) ||
                other.senderId == senderId) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.deliveryStatus, deliveryStatus) ||
                other.deliveryStatus == deliveryStatus) &&
            (identical(other.clientMessageId, clientMessageId) ||
                other.clientMessageId == clientMessageId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      id,
      imageKey,
      text,
      senderId,
      createdAt,
      deliveryStatus,
      clientMessageId,
    );
  }

  @override
  String toString() {
    return 'ChatMessageDto(id: $id, imageKey: $imageKey, text: $text, senderId: $senderId, createdAt: $createdAt, deliveryStatus: $deliveryStatus, clientMessageId: $clientMessageId)';
  }
}

/// @nodoc
abstract mixin class _$ChatMessageDtoCopyWith<$Res>
    implements $ChatMessageDtoCopyWith<$Res> {
  factory _$ChatMessageDtoCopyWith(
    _ChatMessageDto value,
    $Res Function(_ChatMessageDto) _then,
  ) = __$ChatMessageDtoCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(readValue: _readId, fromJson: _trimmedId) String id,
    @JsonKey(readValue: _readImageReference) String imageKey,
    @JsonKey(readValue: _readText, fromJson: _text) String text,
    @JsonKey(readValue: _readSender, fromJson: _readSenderId) String senderId,
    @JsonKey(readValue: _readCreatedAt, fromJson: _createdAt)
    DateTime createdAt,
    @JsonKey(readValue: _readDeliveryStatus, fromJson: _deliveryStatus)
    ChatMessageDeliveryStatus deliveryStatus,
    @JsonKey(name: 'client_message_id', fromJson: _clientMessageId)
    String clientMessageId,
  });
}

/// @nodoc
class __$ChatMessageDtoCopyWithImpl<$Res>
    implements _$ChatMessageDtoCopyWith<$Res> {
  __$ChatMessageDtoCopyWithImpl(this._self, this._then);

  final _ChatMessageDto _self;
  final $Res Function(_ChatMessageDto) _then;

  /// Create a copy of ChatMessageDto
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? imageKey = null,
    Object? text = null,
    Object? senderId = null,
    Object? createdAt = null,
    Object? deliveryStatus = null,
    Object? clientMessageId = null,
  }) {
    return _then(
      _ChatMessageDto(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        imageKey: null == imageKey
            ? _self.imageKey
            : imageKey // ignore: cast_nullable_to_non_nullable
                  as String,
        text: null == text
            ? _self.text
            : text // ignore: cast_nullable_to_non_nullable
                  as String,
        senderId: null == senderId
            ? _self.senderId
            : senderId // ignore: cast_nullable_to_non_nullable
                  as String,
        createdAt: null == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        deliveryStatus: null == deliveryStatus
            ? _self.deliveryStatus
            : deliveryStatus // ignore: cast_nullable_to_non_nullable
                  as ChatMessageDeliveryStatus,
        clientMessageId: null == clientMessageId
            ? _self.clientMessageId
            : clientMessageId // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}
