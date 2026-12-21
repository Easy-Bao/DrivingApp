// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'chat_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ChatState {
  List<ChatMessage> get messages;
  ChatPeer? get peer;
  bool get isSendingImage;
  bool get isLoadingHistory;
  bool get hasOlderMessages;
  bool get isLoadingOlderMessages;
  bool get isConnecting;
  bool get isConnected;
  bool get isRoomLocked;
  bool get isPeerTyping;
  String get lockReasonMessage;
  String? get errorMessage;
  bool get isAccessDenied;

  /// The server opened this room for the user, so text and pictures can go
  /// over plain requests while the live connection is down.
  bool get isRoomOpen;

  /// Create a copy of ChatState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ChatStateCopyWith<ChatState> get copyWith =>
      _$ChatStateCopyWithImpl<ChatState>(this as ChatState, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as ChatState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ChatState &&
            const DeepCollectionEquality().equals(
              other.messages,
              _this.messages,
            ) &&
            (identical(other.peer, _this.peer) || other.peer == _this.peer) &&
            (identical(other.isSendingImage, _this.isSendingImage) ||
                other.isSendingImage == _this.isSendingImage) &&
            (identical(other.isLoadingHistory, _this.isLoadingHistory) ||
                other.isLoadingHistory == _this.isLoadingHistory) &&
            (identical(other.hasOlderMessages, _this.hasOlderMessages) ||
                other.hasOlderMessages == _this.hasOlderMessages) &&
            (identical(
                  other.isLoadingOlderMessages,
                  _this.isLoadingOlderMessages,
                ) ||
                other.isLoadingOlderMessages == _this.isLoadingOlderMessages) &&
            (identical(other.isConnecting, _this.isConnecting) ||
                other.isConnecting == _this.isConnecting) &&
            (identical(other.isConnected, _this.isConnected) ||
                other.isConnected == _this.isConnected) &&
            (identical(other.isRoomLocked, _this.isRoomLocked) ||
                other.isRoomLocked == _this.isRoomLocked) &&
            (identical(other.isPeerTyping, _this.isPeerTyping) ||
                other.isPeerTyping == _this.isPeerTyping) &&
            (identical(other.lockReasonMessage, _this.lockReasonMessage) ||
                other.lockReasonMessage == _this.lockReasonMessage) &&
            (identical(other.errorMessage, _this.errorMessage) ||
                other.errorMessage == _this.errorMessage) &&
            (identical(other.isAccessDenied, _this.isAccessDenied) ||
                other.isAccessDenied == _this.isAccessDenied) &&
            (identical(other.isRoomOpen, _this.isRoomOpen) ||
                other.isRoomOpen == _this.isRoomOpen));
  }

  @override
  int get hashCode {
    final _this = this as ChatState;
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_this.messages),
      _this.peer,
      _this.isSendingImage,
      _this.isLoadingHistory,
      _this.hasOlderMessages,
      _this.isLoadingOlderMessages,
      _this.isConnecting,
      _this.isConnected,
      _this.isRoomLocked,
      _this.isPeerTyping,
      _this.lockReasonMessage,
      _this.errorMessage,
      _this.isAccessDenied,
      _this.isRoomOpen,
    );
  }

  @override
  String toString() {
    final _this = this as ChatState;
    return 'ChatState(messages: ${_this.messages}, peer: ${_this.peer}, isSendingImage: ${_this.isSendingImage}, isLoadingHistory: ${_this.isLoadingHistory}, hasOlderMessages: ${_this.hasOlderMessages}, isLoadingOlderMessages: ${_this.isLoadingOlderMessages}, isConnecting: ${_this.isConnecting}, isConnected: ${_this.isConnected}, isRoomLocked: ${_this.isRoomLocked}, isPeerTyping: ${_this.isPeerTyping}, lockReasonMessage: ${_this.lockReasonMessage}, errorMessage: ${_this.errorMessage}, isAccessDenied: ${_this.isAccessDenied}, isRoomOpen: ${_this.isRoomOpen})';
  }
}

/// @nodoc
abstract mixin class $ChatStateCopyWith<$Res> {
  factory $ChatStateCopyWith(ChatState value, $Res Function(ChatState) _then) =
      _$ChatStateCopyWithImpl;
  @useResult
  $Res call({
    List<ChatMessage> messages,
    ChatPeer? peer,
    bool isSendingImage,
    bool isLoadingHistory,
    bool hasOlderMessages,
    bool isLoadingOlderMessages,
    bool isConnecting,
    bool isConnected,
    bool isRoomLocked,
    bool isPeerTyping,
    String lockReasonMessage,
    String? errorMessage,
    bool isAccessDenied,
    bool isRoomOpen,
  });

  $ChatPeerCopyWith<$Res>? get peer;
}

/// @nodoc
class _$ChatStateCopyWithImpl<$Res> implements $ChatStateCopyWith<$Res> {
  _$ChatStateCopyWithImpl(this._self, this._then);

  final ChatState _self;
  final $Res Function(ChatState) _then;

  /// Create a copy of ChatState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? messages = null,
    Object? peer = freezed,
    Object? isSendingImage = null,
    Object? isLoadingHistory = null,
    Object? hasOlderMessages = null,
    Object? isLoadingOlderMessages = null,
    Object? isConnecting = null,
    Object? isConnected = null,
    Object? isRoomLocked = null,
    Object? isPeerTyping = null,
    Object? lockReasonMessage = null,
    Object? errorMessage = freezed,
    Object? isAccessDenied = null,
    Object? isRoomOpen = null,
  }) {
    return _then(
      ChatState(
        messages: null == messages
            ? _self.messages
            : messages // ignore: cast_nullable_to_non_nullable
                  as List<ChatMessage>,
        peer: freezed == peer
            ? _self.peer
            : peer // ignore: cast_nullable_to_non_nullable
                  as ChatPeer?,
        isSendingImage: null == isSendingImage
            ? _self.isSendingImage
            : isSendingImage // ignore: cast_nullable_to_non_nullable
                  as bool,
        isLoadingHistory: null == isLoadingHistory
            ? _self.isLoadingHistory
            : isLoadingHistory // ignore: cast_nullable_to_non_nullable
                  as bool,
        hasOlderMessages: null == hasOlderMessages
            ? _self.hasOlderMessages
            : hasOlderMessages // ignore: cast_nullable_to_non_nullable
                  as bool,
        isLoadingOlderMessages: null == isLoadingOlderMessages
            ? _self.isLoadingOlderMessages
            : isLoadingOlderMessages // ignore: cast_nullable_to_non_nullable
                  as bool,
        isConnecting: null == isConnecting
            ? _self.isConnecting
            : isConnecting // ignore: cast_nullable_to_non_nullable
                  as bool,
        isConnected: null == isConnected
            ? _self.isConnected
            : isConnected // ignore: cast_nullable_to_non_nullable
                  as bool,
        isRoomLocked: null == isRoomLocked
            ? _self.isRoomLocked
            : isRoomLocked // ignore: cast_nullable_to_non_nullable
                  as bool,
        isPeerTyping: null == isPeerTyping
            ? _self.isPeerTyping
            : isPeerTyping // ignore: cast_nullable_to_non_nullable
                  as bool,
        lockReasonMessage: null == lockReasonMessage
            ? _self.lockReasonMessage
            : lockReasonMessage // ignore: cast_nullable_to_non_nullable
                  as String,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        isAccessDenied: null == isAccessDenied
            ? _self.isAccessDenied
            : isAccessDenied // ignore: cast_nullable_to_non_nullable
                  as bool,
        isRoomOpen: null == isRoomOpen
            ? _self.isRoomOpen
            : isRoomOpen // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }

  /// Create a copy of ChatState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ChatPeerCopyWith<$Res>? get peer {
    if (_self.peer == null) {
      return null;
    }

    return $ChatPeerCopyWith<$Res>(_self.peer!, (value) {
      return _then(_self.copyWith(peer: value));
    });
  }
}

/// @nodoc

class _ChatState extends ChatState {
  const _ChatState({
    List<ChatMessage> messages = const [],
    this.peer,
    this.isSendingImage = false,
    this.isLoadingHistory = false,
    this.hasOlderMessages = false,
    this.isLoadingOlderMessages = false,
    this.isConnecting = false,
    this.isConnected = false,
    this.isRoomLocked = false,
    this.isPeerTyping = false,
    this.lockReasonMessage = 'Chat is closed for this trip.',
    this.errorMessage,
    this.isAccessDenied = false,
    this.isRoomOpen = false,
  }) : _messages = messages,
       super._();

  final List<ChatMessage> _messages;
  @override
  @JsonKey()
  List<ChatMessage> get messages {
    if (_messages is EqualUnmodifiableListView) return _messages;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_messages);
  }

  @override
  final ChatPeer? peer;
  @override
  @JsonKey()
  final bool isSendingImage;
  @override
  @JsonKey()
  final bool isLoadingHistory;
  @override
  @JsonKey()
  final bool hasOlderMessages;
  @override
  @JsonKey()
  final bool isLoadingOlderMessages;
  @override
  @JsonKey()
  final bool isConnecting;
  @override
  @JsonKey()
  final bool isConnected;
  @override
  @JsonKey()
  final bool isRoomLocked;
  @override
  @JsonKey()
  final bool isPeerTyping;
  @override
  @JsonKey()
  final String lockReasonMessage;
  @override
  final String? errorMessage;
  @override
  @JsonKey()
  final bool isAccessDenied;

  /// The server opened this room for the user, so text and pictures can go
  /// over plain requests while the live connection is down.
  @override
  @JsonKey()
  final bool isRoomOpen;

  /// Create a copy of ChatState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ChatStateCopyWith<_ChatState> get copyWith =>
      __$ChatStateCopyWithImpl<_ChatState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ChatState &&
            const DeepCollectionEquality().equals(other.messages, _messages) &&
            (identical(other.peer, peer) || other.peer == peer) &&
            (identical(other.isSendingImage, isSendingImage) ||
                other.isSendingImage == isSendingImage) &&
            (identical(other.isLoadingHistory, isLoadingHistory) ||
                other.isLoadingHistory == isLoadingHistory) &&
            (identical(other.hasOlderMessages, hasOlderMessages) ||
                other.hasOlderMessages == hasOlderMessages) &&
            (identical(other.isLoadingOlderMessages, isLoadingOlderMessages) ||
                other.isLoadingOlderMessages == isLoadingOlderMessages) &&
            (identical(other.isConnecting, isConnecting) ||
                other.isConnecting == isConnecting) &&
            (identical(other.isConnected, isConnected) ||
                other.isConnected == isConnected) &&
            (identical(other.isRoomLocked, isRoomLocked) ||
                other.isRoomLocked == isRoomLocked) &&
            (identical(other.isPeerTyping, isPeerTyping) ||
                other.isPeerTyping == isPeerTyping) &&
            (identical(other.lockReasonMessage, lockReasonMessage) ||
                other.lockReasonMessage == lockReasonMessage) &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage) &&
            (identical(other.isAccessDenied, isAccessDenied) ||
                other.isAccessDenied == isAccessDenied) &&
            (identical(other.isRoomOpen, isRoomOpen) ||
                other.isRoomOpen == isRoomOpen));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_messages),
      peer,
      isSendingImage,
      isLoadingHistory,
      hasOlderMessages,
      isLoadingOlderMessages,
      isConnecting,
      isConnected,
      isRoomLocked,
      isPeerTyping,
      lockReasonMessage,
      errorMessage,
      isAccessDenied,
      isRoomOpen,
    );
  }

  @override
  String toString() {
    return 'ChatState(messages: $messages, peer: $peer, isSendingImage: $isSendingImage, isLoadingHistory: $isLoadingHistory, hasOlderMessages: $hasOlderMessages, isLoadingOlderMessages: $isLoadingOlderMessages, isConnecting: $isConnecting, isConnected: $isConnected, isRoomLocked: $isRoomLocked, isPeerTyping: $isPeerTyping, lockReasonMessage: $lockReasonMessage, errorMessage: $errorMessage, isAccessDenied: $isAccessDenied, isRoomOpen: $isRoomOpen)';
  }
}

/// @nodoc
abstract mixin class _$ChatStateCopyWith<$Res>
    implements $ChatStateCopyWith<$Res> {
  factory _$ChatStateCopyWith(
    _ChatState value,
    $Res Function(_ChatState) _then,
  ) = __$ChatStateCopyWithImpl;
  @override
  @useResult
  $Res call({
    List<ChatMessage> messages,
    ChatPeer? peer,
    bool isSendingImage,
    bool isLoadingHistory,
    bool hasOlderMessages,
    bool isLoadingOlderMessages,
    bool isConnecting,
    bool isConnected,
    bool isRoomLocked,
    bool isPeerTyping,
    String lockReasonMessage,
    String? errorMessage,
    bool isAccessDenied,
    bool isRoomOpen,
  });

  @override
  $ChatPeerCopyWith<$Res>? get peer;
}

/// @nodoc
class __$ChatStateCopyWithImpl<$Res> implements _$ChatStateCopyWith<$Res> {
  __$ChatStateCopyWithImpl(this._self, this._then);

  final _ChatState _self;
  final $Res Function(_ChatState) _then;

  /// Create a copy of ChatState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? messages = null,
    Object? peer = freezed,
    Object? isSendingImage = null,
    Object? isLoadingHistory = null,
    Object? hasOlderMessages = null,
    Object? isLoadingOlderMessages = null,
    Object? isConnecting = null,
    Object? isConnected = null,
    Object? isRoomLocked = null,
    Object? isPeerTyping = null,
    Object? lockReasonMessage = null,
    Object? errorMessage = freezed,
    Object? isAccessDenied = null,
    Object? isRoomOpen = null,
  }) {
    return _then(
      _ChatState(
        messages: null == messages
            ? _self._messages
            : messages // ignore: cast_nullable_to_non_nullable
                  as List<ChatMessage>,
        peer: freezed == peer
            ? _self.peer
            : peer // ignore: cast_nullable_to_non_nullable
                  as ChatPeer?,
        isSendingImage: null == isSendingImage
            ? _self.isSendingImage
            : isSendingImage // ignore: cast_nullable_to_non_nullable
                  as bool,
        isLoadingHistory: null == isLoadingHistory
            ? _self.isLoadingHistory
            : isLoadingHistory // ignore: cast_nullable_to_non_nullable
                  as bool,
        hasOlderMessages: null == hasOlderMessages
            ? _self.hasOlderMessages
            : hasOlderMessages // ignore: cast_nullable_to_non_nullable
                  as bool,
        isLoadingOlderMessages: null == isLoadingOlderMessages
            ? _self.isLoadingOlderMessages
            : isLoadingOlderMessages // ignore: cast_nullable_to_non_nullable
                  as bool,
        isConnecting: null == isConnecting
            ? _self.isConnecting
            : isConnecting // ignore: cast_nullable_to_non_nullable
                  as bool,
        isConnected: null == isConnected
            ? _self.isConnected
            : isConnected // ignore: cast_nullable_to_non_nullable
                  as bool,
        isRoomLocked: null == isRoomLocked
            ? _self.isRoomLocked
            : isRoomLocked // ignore: cast_nullable_to_non_nullable
                  as bool,
        isPeerTyping: null == isPeerTyping
            ? _self.isPeerTyping
            : isPeerTyping // ignore: cast_nullable_to_non_nullable
                  as bool,
        lockReasonMessage: null == lockReasonMessage
            ? _self.lockReasonMessage
            : lockReasonMessage // ignore: cast_nullable_to_non_nullable
                  as String,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        isAccessDenied: null == isAccessDenied
            ? _self.isAccessDenied
            : isAccessDenied // ignore: cast_nullable_to_non_nullable
                  as bool,
        isRoomOpen: null == isRoomOpen
            ? _self.isRoomOpen
            : isRoomOpen // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }

  /// Create a copy of ChatState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $ChatPeerCopyWith<$Res>? get peer {
    if (_self.peer == null) {
      return null;
    }

    return $ChatPeerCopyWith<$Res>(_self.peer!, (value) {
      return _then(_self.copyWith(peer: value));
    });
  }
}
