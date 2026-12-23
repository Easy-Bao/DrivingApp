// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'inbox_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$InboxState {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is InboxState);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'InboxState()';
  }
}

/// @nodoc
class $InboxStateCopyWith<$Res> {
  $InboxStateCopyWith(InboxState _, $Res Function(InboxState) __);
}

/// @nodoc

class InboxInitialState implements InboxState {
  const InboxInitialState();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is InboxInitialState);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'InboxState.initial()';
  }
}

/// @nodoc

class InboxLoadingState implements InboxState {
  const InboxLoadingState();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is InboxLoadingState);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'InboxState.loading()';
  }
}

/// @nodoc

class InboxLoadedState implements InboxState {
  const InboxLoadedState(
    List<InboxNotification> notifications, {
    this.hasMore = false,
    this.nextOffset,
    this.isLoadingMore = false,
    this.loadMoreError,
    this.isMarkingAllRead = false,
    this.markAllReadError,
    this.dismissError,
    this.refreshError,
  }) : _notifications = notifications;

  final List<InboxNotification> _notifications;
  List<InboxNotification> get notifications {
    if (_notifications is EqualUnmodifiableListView) return _notifications;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_notifications);
  }

  @JsonKey()
  final bool hasMore;
  final int? nextOffset;
  @JsonKey()
  final bool isLoadingMore;
  final String? loadMoreError;
  @JsonKey()
  final bool isMarkingAllRead;
  final String? markAllReadError;
  final String? dismissError;
  final String? refreshError;

  /// Create a copy of InboxState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $InboxLoadedStateCopyWith<InboxLoadedState> get copyWith =>
      _$InboxLoadedStateCopyWithImpl<InboxLoadedState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is InboxLoadedState &&
            const DeepCollectionEquality().equals(
              other.notifications,
              _notifications,
            ) &&
            (identical(other.hasMore, hasMore) || other.hasMore == hasMore) &&
            (identical(other.nextOffset, nextOffset) ||
                other.nextOffset == nextOffset) &&
            (identical(other.isLoadingMore, isLoadingMore) ||
                other.isLoadingMore == isLoadingMore) &&
            (identical(other.loadMoreError, loadMoreError) ||
                other.loadMoreError == loadMoreError) &&
            (identical(other.isMarkingAllRead, isMarkingAllRead) ||
                other.isMarkingAllRead == isMarkingAllRead) &&
            (identical(other.markAllReadError, markAllReadError) ||
                other.markAllReadError == markAllReadError) &&
            (identical(other.dismissError, dismissError) ||
                other.dismissError == dismissError) &&
            (identical(other.refreshError, refreshError) ||
                other.refreshError == refreshError));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_notifications),
      hasMore,
      nextOffset,
      isLoadingMore,
      loadMoreError,
      isMarkingAllRead,
      markAllReadError,
      dismissError,
      refreshError,
    );
  }

  @override
  String toString() {
    return 'InboxState.loaded(notifications: $notifications, hasMore: $hasMore, nextOffset: $nextOffset, isLoadingMore: $isLoadingMore, loadMoreError: $loadMoreError, isMarkingAllRead: $isMarkingAllRead, markAllReadError: $markAllReadError, dismissError: $dismissError, refreshError: $refreshError)';
  }
}

/// @nodoc
abstract mixin class $InboxLoadedStateCopyWith<$Res>
    implements $InboxStateCopyWith<$Res> {
  factory $InboxLoadedStateCopyWith(
    InboxLoadedState value,
    $Res Function(InboxLoadedState) _then,
  ) = _$InboxLoadedStateCopyWithImpl;
  @useResult
  $Res call({
    List<InboxNotification> notifications,
    bool hasMore,
    int? nextOffset,
    bool isLoadingMore,
    String? loadMoreError,
    bool isMarkingAllRead,
    String? markAllReadError,
    String? dismissError,
    String? refreshError,
  });
}

/// @nodoc
class _$InboxLoadedStateCopyWithImpl<$Res>
    implements $InboxLoadedStateCopyWith<$Res> {
  _$InboxLoadedStateCopyWithImpl(this._self, this._then);

  final InboxLoadedState _self;
  final $Res Function(InboxLoadedState) _then;

  /// Create a copy of InboxState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? notifications = null,
    Object? hasMore = null,
    Object? nextOffset = freezed,
    Object? isLoadingMore = null,
    Object? loadMoreError = freezed,
    Object? isMarkingAllRead = null,
    Object? markAllReadError = freezed,
    Object? dismissError = freezed,
    Object? refreshError = freezed,
  }) {
    return _then(
      InboxLoadedState(
        null == notifications
            ? _self._notifications
            : notifications // ignore: cast_nullable_to_non_nullable
                  as List<InboxNotification>,
        hasMore: null == hasMore
            ? _self.hasMore
            : hasMore // ignore: cast_nullable_to_non_nullable
                  as bool,
        nextOffset: freezed == nextOffset
            ? _self.nextOffset
            : nextOffset // ignore: cast_nullable_to_non_nullable
                  as int?,
        isLoadingMore: null == isLoadingMore
            ? _self.isLoadingMore
            : isLoadingMore // ignore: cast_nullable_to_non_nullable
                  as bool,
        loadMoreError: freezed == loadMoreError
            ? _self.loadMoreError
            : loadMoreError // ignore: cast_nullable_to_non_nullable
                  as String?,
        isMarkingAllRead: null == isMarkingAllRead
            ? _self.isMarkingAllRead
            : isMarkingAllRead // ignore: cast_nullable_to_non_nullable
                  as bool,
        markAllReadError: freezed == markAllReadError
            ? _self.markAllReadError
            : markAllReadError // ignore: cast_nullable_to_non_nullable
                  as String?,
        dismissError: freezed == dismissError
            ? _self.dismissError
            : dismissError // ignore: cast_nullable_to_non_nullable
                  as String?,
        refreshError: freezed == refreshError
            ? _self.refreshError
            : refreshError // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class InboxErrorState implements InboxState {
  const InboxErrorState(this.message, {this.isConnectionError = false});

  final String message;
  @JsonKey()
  final bool isConnectionError;

  /// Create a copy of InboxState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $InboxErrorStateCopyWith<InboxErrorState> get copyWith =>
      _$InboxErrorStateCopyWithImpl<InboxErrorState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is InboxErrorState &&
            (identical(other.message, message) || other.message == message) &&
            (identical(other.isConnectionError, isConnectionError) ||
                other.isConnectionError == isConnectionError));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, message, isConnectionError);
  }

  @override
  String toString() {
    return 'InboxState.error(message: $message, isConnectionError: $isConnectionError)';
  }
}

/// @nodoc
abstract mixin class $InboxErrorStateCopyWith<$Res>
    implements $InboxStateCopyWith<$Res> {
  factory $InboxErrorStateCopyWith(
    InboxErrorState value,
    $Res Function(InboxErrorState) _then,
  ) = _$InboxErrorStateCopyWithImpl;
  @useResult
  $Res call({String message, bool isConnectionError});
}

/// @nodoc
class _$InboxErrorStateCopyWithImpl<$Res>
    implements $InboxErrorStateCopyWith<$Res> {
  _$InboxErrorStateCopyWithImpl(this._self, this._then);

  final InboxErrorState _self;
  final $Res Function(InboxErrorState) _then;

  /// Create a copy of InboxState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? message = null, Object? isConnectionError = null}) {
    return _then(
      InboxErrorState(
        null == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
        isConnectionError: null == isConnectionError
            ? _self.isConnectionError
            : isConnectionError // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}
