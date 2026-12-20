// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'notifications_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$NotificationsState {
  List<DriverNotification> get items;
  List<LostItemRequest> get lostItems;
  int? get answeringLostItemId;
  bool get isLoading;
  bool get isLoadingMore;
  bool get hasLoaded;
  bool get hasMore;
  int? get nextOffset;
  String? get errorMessage;

  /// Create a copy of NotificationsState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $NotificationsStateCopyWith<NotificationsState> get copyWith =>
      _$NotificationsStateCopyWithImpl<NotificationsState>(
        this as NotificationsState,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as NotificationsState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is NotificationsState &&
            const DeepCollectionEquality().equals(other.items, _this.items) &&
            const DeepCollectionEquality().equals(
              other.lostItems,
              _this.lostItems,
            ) &&
            (identical(other.answeringLostItemId, _this.answeringLostItemId) ||
                other.answeringLostItemId == _this.answeringLostItemId) &&
            (identical(other.isLoading, _this.isLoading) ||
                other.isLoading == _this.isLoading) &&
            (identical(other.isLoadingMore, _this.isLoadingMore) ||
                other.isLoadingMore == _this.isLoadingMore) &&
            (identical(other.hasLoaded, _this.hasLoaded) ||
                other.hasLoaded == _this.hasLoaded) &&
            (identical(other.hasMore, _this.hasMore) ||
                other.hasMore == _this.hasMore) &&
            (identical(other.nextOffset, _this.nextOffset) ||
                other.nextOffset == _this.nextOffset) &&
            (identical(other.errorMessage, _this.errorMessage) ||
                other.errorMessage == _this.errorMessage));
  }

  @override
  int get hashCode {
    final _this = this as NotificationsState;
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_this.items),
      const DeepCollectionEquality().hash(_this.lostItems),
      _this.answeringLostItemId,
      _this.isLoading,
      _this.isLoadingMore,
      _this.hasLoaded,
      _this.hasMore,
      _this.nextOffset,
      _this.errorMessage,
    );
  }

  @override
  String toString() {
    final _this = this as NotificationsState;
    return 'NotificationsState(items: ${_this.items}, lostItems: ${_this.lostItems}, answeringLostItemId: ${_this.answeringLostItemId}, isLoading: ${_this.isLoading}, isLoadingMore: ${_this.isLoadingMore}, hasLoaded: ${_this.hasLoaded}, hasMore: ${_this.hasMore}, nextOffset: ${_this.nextOffset}, errorMessage: ${_this.errorMessage})';
  }
}

/// @nodoc
abstract mixin class $NotificationsStateCopyWith<$Res> {
  factory $NotificationsStateCopyWith(
    NotificationsState value,
    $Res Function(NotificationsState) _then,
  ) = _$NotificationsStateCopyWithImpl;
  @useResult
  $Res call({
    List<DriverNotification> items,
    List<LostItemRequest> lostItems,
    int? answeringLostItemId,
    bool isLoading,
    bool isLoadingMore,
    bool hasLoaded,
    bool hasMore,
    int? nextOffset,
    String? errorMessage,
  });
}

/// @nodoc
class _$NotificationsStateCopyWithImpl<$Res>
    implements $NotificationsStateCopyWith<$Res> {
  _$NotificationsStateCopyWithImpl(this._self, this._then);

  final NotificationsState _self;
  final $Res Function(NotificationsState) _then;

  /// Create a copy of NotificationsState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? items = null,
    Object? lostItems = null,
    Object? answeringLostItemId = freezed,
    Object? isLoading = null,
    Object? isLoadingMore = null,
    Object? hasLoaded = null,
    Object? hasMore = null,
    Object? nextOffset = freezed,
    Object? errorMessage = freezed,
  }) {
    return _then(
      NotificationsState(
        items: null == items
            ? _self.items
            : items // ignore: cast_nullable_to_non_nullable
                  as List<DriverNotification>,
        lostItems: null == lostItems
            ? _self.lostItems
            : lostItems // ignore: cast_nullable_to_non_nullable
                  as List<LostItemRequest>,
        answeringLostItemId: freezed == answeringLostItemId
            ? _self.answeringLostItemId
            : answeringLostItemId // ignore: cast_nullable_to_non_nullable
                  as int?,
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        isLoadingMore: null == isLoadingMore
            ? _self.isLoadingMore
            : isLoadingMore // ignore: cast_nullable_to_non_nullable
                  as bool,
        hasLoaded: null == hasLoaded
            ? _self.hasLoaded
            : hasLoaded // ignore: cast_nullable_to_non_nullable
                  as bool,
        hasMore: null == hasMore
            ? _self.hasMore
            : hasMore // ignore: cast_nullable_to_non_nullable
                  as bool,
        nextOffset: freezed == nextOffset
            ? _self.nextOffset
            : nextOffset // ignore: cast_nullable_to_non_nullable
                  as int?,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _NotificationsState extends NotificationsState {
  const _NotificationsState({
    List<DriverNotification> items = const <DriverNotification>[],
    List<LostItemRequest> lostItems = const <LostItemRequest>[],
    this.answeringLostItemId,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasLoaded = false,
    this.hasMore = false,
    this.nextOffset,
    this.errorMessage,
  }) : _items = items,
       _lostItems = lostItems,
       super._();

  final List<DriverNotification> _items;
  @override
  @JsonKey()
  List<DriverNotification> get items {
    if (_items is EqualUnmodifiableListView) return _items;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_items);
  }

  final List<LostItemRequest> _lostItems;
  @override
  @JsonKey()
  List<LostItemRequest> get lostItems {
    if (_lostItems is EqualUnmodifiableListView) return _lostItems;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_lostItems);
  }

  @override
  final int? answeringLostItemId;
  @override
  @JsonKey()
  final bool isLoading;
  @override
  @JsonKey()
  final bool isLoadingMore;
  @override
  @JsonKey()
  final bool hasLoaded;
  @override
  @JsonKey()
  final bool hasMore;
  @override
  final int? nextOffset;
  @override
  final String? errorMessage;

  /// Create a copy of NotificationsState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$NotificationsStateCopyWith<_NotificationsState> get copyWith =>
      __$NotificationsStateCopyWithImpl<_NotificationsState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _NotificationsState &&
            const DeepCollectionEquality().equals(other.items, _items) &&
            const DeepCollectionEquality().equals(
              other.lostItems,
              _lostItems,
            ) &&
            (identical(other.answeringLostItemId, answeringLostItemId) ||
                other.answeringLostItemId == answeringLostItemId) &&
            (identical(other.isLoading, isLoading) ||
                other.isLoading == isLoading) &&
            (identical(other.isLoadingMore, isLoadingMore) ||
                other.isLoadingMore == isLoadingMore) &&
            (identical(other.hasLoaded, hasLoaded) ||
                other.hasLoaded == hasLoaded) &&
            (identical(other.hasMore, hasMore) || other.hasMore == hasMore) &&
            (identical(other.nextOffset, nextOffset) ||
                other.nextOffset == nextOffset) &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_items),
      const DeepCollectionEquality().hash(_lostItems),
      answeringLostItemId,
      isLoading,
      isLoadingMore,
      hasLoaded,
      hasMore,
      nextOffset,
      errorMessage,
    );
  }

  @override
  String toString() {
    return 'NotificationsState(items: $items, lostItems: $lostItems, answeringLostItemId: $answeringLostItemId, isLoading: $isLoading, isLoadingMore: $isLoadingMore, hasLoaded: $hasLoaded, hasMore: $hasMore, nextOffset: $nextOffset, errorMessage: $errorMessage)';
  }
}

/// @nodoc
abstract mixin class _$NotificationsStateCopyWith<$Res>
    implements $NotificationsStateCopyWith<$Res> {
  factory _$NotificationsStateCopyWith(
    _NotificationsState value,
    $Res Function(_NotificationsState) _then,
  ) = __$NotificationsStateCopyWithImpl;
  @override
  @useResult
  $Res call({
    List<DriverNotification> items,
    List<LostItemRequest> lostItems,
    int? answeringLostItemId,
    bool isLoading,
    bool isLoadingMore,
    bool hasLoaded,
    bool hasMore,
    int? nextOffset,
    String? errorMessage,
  });
}

/// @nodoc
class __$NotificationsStateCopyWithImpl<$Res>
    implements _$NotificationsStateCopyWith<$Res> {
  __$NotificationsStateCopyWithImpl(this._self, this._then);

  final _NotificationsState _self;
  final $Res Function(_NotificationsState) _then;

  /// Create a copy of NotificationsState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? items = null,
    Object? lostItems = null,
    Object? answeringLostItemId = freezed,
    Object? isLoading = null,
    Object? isLoadingMore = null,
    Object? hasLoaded = null,
    Object? hasMore = null,
    Object? nextOffset = freezed,
    Object? errorMessage = freezed,
  }) {
    return _then(
      _NotificationsState(
        items: null == items
            ? _self._items
            : items // ignore: cast_nullable_to_non_nullable
                  as List<DriverNotification>,
        lostItems: null == lostItems
            ? _self._lostItems
            : lostItems // ignore: cast_nullable_to_non_nullable
                  as List<LostItemRequest>,
        answeringLostItemId: freezed == answeringLostItemId
            ? _self.answeringLostItemId
            : answeringLostItemId // ignore: cast_nullable_to_non_nullable
                  as int?,
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        isLoadingMore: null == isLoadingMore
            ? _self.isLoadingMore
            : isLoadingMore // ignore: cast_nullable_to_non_nullable
                  as bool,
        hasLoaded: null == hasLoaded
            ? _self.hasLoaded
            : hasLoaded // ignore: cast_nullable_to_non_nullable
                  as bool,
        hasMore: null == hasMore
            ? _self.hasMore
            : hasMore // ignore: cast_nullable_to_non_nullable
                  as bool,
        nextOffset: freezed == nextOffset
            ? _self.nextOffset
            : nextOffset // ignore: cast_nullable_to_non_nullable
                  as int?,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}
