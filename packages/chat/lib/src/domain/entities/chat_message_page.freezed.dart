// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'chat_message_page.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ChatMessagePage {
  List<ChatMessage> get messages;

  /// Whether the server holds messages older than this page.
  bool get hasMore;

  /// Create a copy of ChatMessagePage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ChatMessagePageCopyWith<ChatMessagePage> get copyWith =>
      _$ChatMessagePageCopyWithImpl<ChatMessagePage>(
        this as ChatMessagePage,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as ChatMessagePage;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ChatMessagePage &&
            const DeepCollectionEquality().equals(
              other.messages,
              _this.messages,
            ) &&
            (identical(other.hasMore, _this.hasMore) ||
                other.hasMore == _this.hasMore));
  }

  @override
  int get hashCode {
    final _this = this as ChatMessagePage;
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_this.messages),
      _this.hasMore,
    );
  }

  @override
  String toString() {
    final _this = this as ChatMessagePage;
    return 'ChatMessagePage(messages: ${_this.messages}, hasMore: ${_this.hasMore})';
  }
}

/// @nodoc
abstract mixin class $ChatMessagePageCopyWith<$Res> {
  factory $ChatMessagePageCopyWith(
    ChatMessagePage value,
    $Res Function(ChatMessagePage) _then,
  ) = _$ChatMessagePageCopyWithImpl;
  @useResult
  $Res call({List<ChatMessage> messages, bool hasMore});
}

/// @nodoc
class _$ChatMessagePageCopyWithImpl<$Res>
    implements $ChatMessagePageCopyWith<$Res> {
  _$ChatMessagePageCopyWithImpl(this._self, this._then);

  final ChatMessagePage _self;
  final $Res Function(ChatMessagePage) _then;

  /// Create a copy of ChatMessagePage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? messages = null, Object? hasMore = null}) {
    return _then(
      ChatMessagePage(
        messages: null == messages
            ? _self.messages
            : messages // ignore: cast_nullable_to_non_nullable
                  as List<ChatMessage>,
        hasMore: null == hasMore
            ? _self.hasMore
            : hasMore // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

class _ChatMessagePage implements ChatMessagePage {
  const _ChatMessagePage({
    required List<ChatMessage> messages,
    this.hasMore = false,
  }) : _messages = messages;

  final List<ChatMessage> _messages;
  @override
  List<ChatMessage> get messages {
    if (_messages is EqualUnmodifiableListView) return _messages;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_messages);
  }

  /// Whether the server holds messages older than this page.
  @override
  @JsonKey()
  final bool hasMore;

  /// Create a copy of ChatMessagePage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ChatMessagePageCopyWith<_ChatMessagePage> get copyWith =>
      __$ChatMessagePageCopyWithImpl<_ChatMessagePage>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ChatMessagePage &&
            const DeepCollectionEquality().equals(other.messages, _messages) &&
            (identical(other.hasMore, hasMore) || other.hasMore == hasMore));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_messages),
      hasMore,
    );
  }

  @override
  String toString() {
    return 'ChatMessagePage(messages: $messages, hasMore: $hasMore)';
  }
}

/// @nodoc
abstract mixin class _$ChatMessagePageCopyWith<$Res>
    implements $ChatMessagePageCopyWith<$Res> {
  factory _$ChatMessagePageCopyWith(
    _ChatMessagePage value,
    $Res Function(_ChatMessagePage) _then,
  ) = __$ChatMessagePageCopyWithImpl;
  @override
  @useResult
  $Res call({List<ChatMessage> messages, bool hasMore});
}

/// @nodoc
class __$ChatMessagePageCopyWithImpl<$Res>
    implements _$ChatMessagePageCopyWith<$Res> {
  __$ChatMessagePageCopyWithImpl(this._self, this._then);

  final _ChatMessagePage _self;
  final $Res Function(_ChatMessagePage) _then;

  /// Create a copy of ChatMessagePage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? messages = null, Object? hasMore = null}) {
    return _then(
      _ChatMessagePage(
        messages: null == messages
            ? _self._messages
            : messages // ignore: cast_nullable_to_non_nullable
                  as List<ChatMessage>,
        hasMore: null == hasMore
            ? _self.hasMore
            : hasMore // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}
