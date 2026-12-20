// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'credits_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CreditsState {
  CreditSummary? get summary;
  List<CreditEntry> get entries;
  List<CreditTopUp> get topUps;
  int? get nextBefore;
  bool get isLoading;
  bool get isLoadingMore;
  String? get errorMessage;
  String? get loadMoreErrorMessage;

  /// Create a copy of CreditsState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $CreditsStateCopyWith<CreditsState> get copyWith =>
      _$CreditsStateCopyWithImpl<CreditsState>(
        this as CreditsState,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as CreditsState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is CreditsState &&
            (identical(other.summary, _this.summary) ||
                other.summary == _this.summary) &&
            const DeepCollectionEquality().equals(
              other.entries,
              _this.entries,
            ) &&
            const DeepCollectionEquality().equals(other.topUps, _this.topUps) &&
            (identical(other.nextBefore, _this.nextBefore) ||
                other.nextBefore == _this.nextBefore) &&
            (identical(other.isLoading, _this.isLoading) ||
                other.isLoading == _this.isLoading) &&
            (identical(other.isLoadingMore, _this.isLoadingMore) ||
                other.isLoadingMore == _this.isLoadingMore) &&
            (identical(other.errorMessage, _this.errorMessage) ||
                other.errorMessage == _this.errorMessage) &&
            (identical(
                  other.loadMoreErrorMessage,
                  _this.loadMoreErrorMessage,
                ) ||
                other.loadMoreErrorMessage == _this.loadMoreErrorMessage));
  }

  @override
  int get hashCode {
    final _this = this as CreditsState;
    return Object.hash(
      runtimeType,
      _this.summary,
      const DeepCollectionEquality().hash(_this.entries),
      const DeepCollectionEquality().hash(_this.topUps),
      _this.nextBefore,
      _this.isLoading,
      _this.isLoadingMore,
      _this.errorMessage,
      _this.loadMoreErrorMessage,
    );
  }

  @override
  String toString() {
    final _this = this as CreditsState;
    return 'CreditsState(summary: ${_this.summary}, entries: ${_this.entries}, topUps: ${_this.topUps}, nextBefore: ${_this.nextBefore}, isLoading: ${_this.isLoading}, isLoadingMore: ${_this.isLoadingMore}, errorMessage: ${_this.errorMessage}, loadMoreErrorMessage: ${_this.loadMoreErrorMessage})';
  }
}

/// @nodoc
abstract mixin class $CreditsStateCopyWith<$Res> {
  factory $CreditsStateCopyWith(
    CreditsState value,
    $Res Function(CreditsState) _then,
  ) = _$CreditsStateCopyWithImpl;
  @useResult
  $Res call({
    CreditSummary? summary,
    List<CreditEntry> entries,
    List<CreditTopUp> topUps,
    int? nextBefore,
    bool isLoading,
    bool isLoadingMore,
    String? errorMessage,
    String? loadMoreErrorMessage,
  });

  $CreditSummaryCopyWith<$Res>? get summary;
}

/// @nodoc
class _$CreditsStateCopyWithImpl<$Res> implements $CreditsStateCopyWith<$Res> {
  _$CreditsStateCopyWithImpl(this._self, this._then);

  final CreditsState _self;
  final $Res Function(CreditsState) _then;

  /// Create a copy of CreditsState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? summary = freezed,
    Object? entries = null,
    Object? topUps = null,
    Object? nextBefore = freezed,
    Object? isLoading = null,
    Object? isLoadingMore = null,
    Object? errorMessage = freezed,
    Object? loadMoreErrorMessage = freezed,
  }) {
    return _then(
      CreditsState(
        summary: freezed == summary
            ? _self.summary
            : summary // ignore: cast_nullable_to_non_nullable
                  as CreditSummary?,
        entries: null == entries
            ? _self.entries
            : entries // ignore: cast_nullable_to_non_nullable
                  as List<CreditEntry>,
        topUps: null == topUps
            ? _self.topUps
            : topUps // ignore: cast_nullable_to_non_nullable
                  as List<CreditTopUp>,
        nextBefore: freezed == nextBefore
            ? _self.nextBefore
            : nextBefore // ignore: cast_nullable_to_non_nullable
                  as int?,
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        isLoadingMore: null == isLoadingMore
            ? _self.isLoadingMore
            : isLoadingMore // ignore: cast_nullable_to_non_nullable
                  as bool,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        loadMoreErrorMessage: freezed == loadMoreErrorMessage
            ? _self.loadMoreErrorMessage
            : loadMoreErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }

  /// Create a copy of CreditsState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $CreditSummaryCopyWith<$Res>? get summary {
    if (_self.summary == null) {
      return null;
    }

    return $CreditSummaryCopyWith<$Res>(_self.summary!, (value) {
      return _then(_self.copyWith(summary: value));
    });
  }
}

/// @nodoc

class _CreditsState extends CreditsState {
  const _CreditsState({
    this.summary,
    List<CreditEntry> entries = const <CreditEntry>[],
    List<CreditTopUp> topUps = const <CreditTopUp>[],
    this.nextBefore,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.errorMessage,
    this.loadMoreErrorMessage,
  }) : _entries = entries,
       _topUps = topUps,
       super._();

  @override
  final CreditSummary? summary;
  final List<CreditEntry> _entries;
  @override
  @JsonKey()
  List<CreditEntry> get entries {
    if (_entries is EqualUnmodifiableListView) return _entries;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_entries);
  }

  final List<CreditTopUp> _topUps;
  @override
  @JsonKey()
  List<CreditTopUp> get topUps {
    if (_topUps is EqualUnmodifiableListView) return _topUps;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_topUps);
  }

  @override
  final int? nextBefore;
  @override
  @JsonKey()
  final bool isLoading;
  @override
  @JsonKey()
  final bool isLoadingMore;
  @override
  final String? errorMessage;
  @override
  final String? loadMoreErrorMessage;

  /// Create a copy of CreditsState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$CreditsStateCopyWith<_CreditsState> get copyWith =>
      __$CreditsStateCopyWithImpl<_CreditsState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _CreditsState &&
            (identical(other.summary, summary) || other.summary == summary) &&
            const DeepCollectionEquality().equals(other.entries, _entries) &&
            const DeepCollectionEquality().equals(other.topUps, _topUps) &&
            (identical(other.nextBefore, nextBefore) ||
                other.nextBefore == nextBefore) &&
            (identical(other.isLoading, isLoading) ||
                other.isLoading == isLoading) &&
            (identical(other.isLoadingMore, isLoadingMore) ||
                other.isLoadingMore == isLoadingMore) &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage) &&
            (identical(other.loadMoreErrorMessage, loadMoreErrorMessage) ||
                other.loadMoreErrorMessage == loadMoreErrorMessage));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      summary,
      const DeepCollectionEquality().hash(_entries),
      const DeepCollectionEquality().hash(_topUps),
      nextBefore,
      isLoading,
      isLoadingMore,
      errorMessage,
      loadMoreErrorMessage,
    );
  }

  @override
  String toString() {
    return 'CreditsState(summary: $summary, entries: $entries, topUps: $topUps, nextBefore: $nextBefore, isLoading: $isLoading, isLoadingMore: $isLoadingMore, errorMessage: $errorMessage, loadMoreErrorMessage: $loadMoreErrorMessage)';
  }
}

/// @nodoc
abstract mixin class _$CreditsStateCopyWith<$Res>
    implements $CreditsStateCopyWith<$Res> {
  factory _$CreditsStateCopyWith(
    _CreditsState value,
    $Res Function(_CreditsState) _then,
  ) = __$CreditsStateCopyWithImpl;
  @override
  @useResult
  $Res call({
    CreditSummary? summary,
    List<CreditEntry> entries,
    List<CreditTopUp> topUps,
    int? nextBefore,
    bool isLoading,
    bool isLoadingMore,
    String? errorMessage,
    String? loadMoreErrorMessage,
  });

  @override
  $CreditSummaryCopyWith<$Res>? get summary;
}

/// @nodoc
class __$CreditsStateCopyWithImpl<$Res>
    implements _$CreditsStateCopyWith<$Res> {
  __$CreditsStateCopyWithImpl(this._self, this._then);

  final _CreditsState _self;
  final $Res Function(_CreditsState) _then;

  /// Create a copy of CreditsState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? summary = freezed,
    Object? entries = null,
    Object? topUps = null,
    Object? nextBefore = freezed,
    Object? isLoading = null,
    Object? isLoadingMore = null,
    Object? errorMessage = freezed,
    Object? loadMoreErrorMessage = freezed,
  }) {
    return _then(
      _CreditsState(
        summary: freezed == summary
            ? _self.summary
            : summary // ignore: cast_nullable_to_non_nullable
                  as CreditSummary?,
        entries: null == entries
            ? _self._entries
            : entries // ignore: cast_nullable_to_non_nullable
                  as List<CreditEntry>,
        topUps: null == topUps
            ? _self._topUps
            : topUps // ignore: cast_nullable_to_non_nullable
                  as List<CreditTopUp>,
        nextBefore: freezed == nextBefore
            ? _self.nextBefore
            : nextBefore // ignore: cast_nullable_to_non_nullable
                  as int?,
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        isLoadingMore: null == isLoadingMore
            ? _self.isLoadingMore
            : isLoadingMore // ignore: cast_nullable_to_non_nullable
                  as bool,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        loadMoreErrorMessage: freezed == loadMoreErrorMessage
            ? _self.loadMoreErrorMessage
            : loadMoreErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }

  /// Create a copy of CreditsState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $CreditSummaryCopyWith<$Res>? get summary {
    if (_self.summary == null) {
      return null;
    }

    return $CreditSummaryCopyWith<$Res>(_self.summary!, (value) {
      return _then(_self.copyWith(summary: value));
    });
  }
}
