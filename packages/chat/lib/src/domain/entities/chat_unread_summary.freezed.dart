// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'chat_unread_summary.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ChatUnreadSummary {
  int get count;

  /// When the other participant last wrote, in UTC, if they have written.
  DateTime? get latestPeerMessageAt;

  /// Create a copy of ChatUnreadSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ChatUnreadSummaryCopyWith<ChatUnreadSummary> get copyWith =>
      _$ChatUnreadSummaryCopyWithImpl<ChatUnreadSummary>(
        this as ChatUnreadSummary,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as ChatUnreadSummary;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ChatUnreadSummary &&
            (identical(other.count, _this.count) ||
                other.count == _this.count) &&
            (identical(other.latestPeerMessageAt, _this.latestPeerMessageAt) ||
                other.latestPeerMessageAt == _this.latestPeerMessageAt));
  }

  @override
  int get hashCode {
    final _this = this as ChatUnreadSummary;
    return Object.hash(runtimeType, _this.count, _this.latestPeerMessageAt);
  }

  @override
  String toString() {
    final _this = this as ChatUnreadSummary;
    return 'ChatUnreadSummary(count: ${_this.count}, latestPeerMessageAt: ${_this.latestPeerMessageAt})';
  }
}

/// @nodoc
abstract mixin class $ChatUnreadSummaryCopyWith<$Res> {
  factory $ChatUnreadSummaryCopyWith(
    ChatUnreadSummary value,
    $Res Function(ChatUnreadSummary) _then,
  ) = _$ChatUnreadSummaryCopyWithImpl;
  @useResult
  $Res call({int count, DateTime? latestPeerMessageAt});
}

/// @nodoc
class _$ChatUnreadSummaryCopyWithImpl<$Res>
    implements $ChatUnreadSummaryCopyWith<$Res> {
  _$ChatUnreadSummaryCopyWithImpl(this._self, this._then);

  final ChatUnreadSummary _self;
  final $Res Function(ChatUnreadSummary) _then;

  /// Create a copy of ChatUnreadSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? count = null, Object? latestPeerMessageAt = freezed}) {
    return _then(
      ChatUnreadSummary(
        count: null == count
            ? _self.count
            : count // ignore: cast_nullable_to_non_nullable
                  as int,
        latestPeerMessageAt: freezed == latestPeerMessageAt
            ? _self.latestPeerMessageAt
            : latestPeerMessageAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc

class _ChatUnreadSummary implements ChatUnreadSummary {
  const _ChatUnreadSummary({required this.count, this.latestPeerMessageAt});

  @override
  final int count;

  /// When the other participant last wrote, in UTC, if they have written.
  @override
  final DateTime? latestPeerMessageAt;

  /// Create a copy of ChatUnreadSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ChatUnreadSummaryCopyWith<_ChatUnreadSummary> get copyWith =>
      __$ChatUnreadSummaryCopyWithImpl<_ChatUnreadSummary>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ChatUnreadSummary &&
            (identical(other.count, count) || other.count == count) &&
            (identical(other.latestPeerMessageAt, latestPeerMessageAt) ||
                other.latestPeerMessageAt == latestPeerMessageAt));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, count, latestPeerMessageAt);
  }

  @override
  String toString() {
    return 'ChatUnreadSummary(count: $count, latestPeerMessageAt: $latestPeerMessageAt)';
  }
}

/// @nodoc
abstract mixin class _$ChatUnreadSummaryCopyWith<$Res>
    implements $ChatUnreadSummaryCopyWith<$Res> {
  factory _$ChatUnreadSummaryCopyWith(
    _ChatUnreadSummary value,
    $Res Function(_ChatUnreadSummary) _then,
  ) = __$ChatUnreadSummaryCopyWithImpl;
  @override
  @useResult
  $Res call({int count, DateTime? latestPeerMessageAt});
}

/// @nodoc
class __$ChatUnreadSummaryCopyWithImpl<$Res>
    implements _$ChatUnreadSummaryCopyWith<$Res> {
  __$ChatUnreadSummaryCopyWithImpl(this._self, this._then);

  final _ChatUnreadSummary _self;
  final $Res Function(_ChatUnreadSummary) _then;

  /// Create a copy of ChatUnreadSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? count = null, Object? latestPeerMessageAt = freezed}) {
    return _then(
      _ChatUnreadSummary(
        count: null == count
            ? _self.count
            : count // ignore: cast_nullable_to_non_nullable
                  as int,
        latestPeerMessageAt: freezed == latestPeerMessageAt
            ? _self.latestPeerMessageAt
            : latestPeerMessageAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}
