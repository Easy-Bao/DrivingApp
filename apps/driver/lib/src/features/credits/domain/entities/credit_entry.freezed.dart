// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'credit_entry.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CreditEntry {
  int get id;
  CreditEntryKind get kind;
  int get amount;
  int get balanceAfter;
  DateTime get createdAt;
  String get bookingReference;
  String get topUpReference;

  /// Create a copy of CreditEntry
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $CreditEntryCopyWith<CreditEntry> get copyWith =>
      _$CreditEntryCopyWithImpl<CreditEntry>(this as CreditEntry, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as CreditEntry;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is CreditEntry &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.kind, _this.kind) || other.kind == _this.kind) &&
            (identical(other.amount, _this.amount) ||
                other.amount == _this.amount) &&
            (identical(other.balanceAfter, _this.balanceAfter) ||
                other.balanceAfter == _this.balanceAfter) &&
            (identical(other.createdAt, _this.createdAt) ||
                other.createdAt == _this.createdAt) &&
            (identical(other.bookingReference, _this.bookingReference) ||
                other.bookingReference == _this.bookingReference) &&
            (identical(other.topUpReference, _this.topUpReference) ||
                other.topUpReference == _this.topUpReference));
  }

  @override
  int get hashCode {
    final _this = this as CreditEntry;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.kind,
      _this.amount,
      _this.balanceAfter,
      _this.createdAt,
      _this.bookingReference,
      _this.topUpReference,
    );
  }

  @override
  String toString() {
    final _this = this as CreditEntry;
    return 'CreditEntry(id: ${_this.id}, kind: ${_this.kind}, amount: ${_this.amount}, balanceAfter: ${_this.balanceAfter}, createdAt: ${_this.createdAt}, bookingReference: ${_this.bookingReference}, topUpReference: ${_this.topUpReference})';
  }
}

/// @nodoc
abstract mixin class $CreditEntryCopyWith<$Res> {
  factory $CreditEntryCopyWith(
    CreditEntry value,
    $Res Function(CreditEntry) _then,
  ) = _$CreditEntryCopyWithImpl;
  @useResult
  $Res call({
    int id,
    CreditEntryKind kind,
    int amount,
    int balanceAfter,
    DateTime createdAt,
    String bookingReference,
    String topUpReference,
  });
}

/// @nodoc
class _$CreditEntryCopyWithImpl<$Res> implements $CreditEntryCopyWith<$Res> {
  _$CreditEntryCopyWithImpl(this._self, this._then);

  final CreditEntry _self;
  final $Res Function(CreditEntry) _then;

  /// Create a copy of CreditEntry
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? kind = null,
    Object? amount = null,
    Object? balanceAfter = null,
    Object? createdAt = null,
    Object? bookingReference = null,
    Object? topUpReference = null,
  }) {
    return _then(
      CreditEntry(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        kind: null == kind
            ? _self.kind
            : kind // ignore: cast_nullable_to_non_nullable
                  as CreditEntryKind,
        amount: null == amount
            ? _self.amount
            : amount // ignore: cast_nullable_to_non_nullable
                  as int,
        balanceAfter: null == balanceAfter
            ? _self.balanceAfter
            : balanceAfter // ignore: cast_nullable_to_non_nullable
                  as int,
        createdAt: null == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        bookingReference: null == bookingReference
            ? _self.bookingReference
            : bookingReference // ignore: cast_nullable_to_non_nullable
                  as String,
        topUpReference: null == topUpReference
            ? _self.topUpReference
            : topUpReference // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _CreditEntry implements CreditEntry {
  const _CreditEntry({
    required this.id,
    required this.kind,
    required this.amount,
    required this.balanceAfter,
    required this.createdAt,
    this.bookingReference = '',
    this.topUpReference = '',
  });

  @override
  final int id;
  @override
  final CreditEntryKind kind;
  @override
  final int amount;
  @override
  final int balanceAfter;
  @override
  final DateTime createdAt;
  @override
  @JsonKey()
  final String bookingReference;
  @override
  @JsonKey()
  final String topUpReference;

  /// Create a copy of CreditEntry
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$CreditEntryCopyWith<_CreditEntry> get copyWith =>
      __$CreditEntryCopyWithImpl<_CreditEntry>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _CreditEntry &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.kind, kind) || other.kind == kind) &&
            (identical(other.amount, amount) || other.amount == amount) &&
            (identical(other.balanceAfter, balanceAfter) ||
                other.balanceAfter == balanceAfter) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.bookingReference, bookingReference) ||
                other.bookingReference == bookingReference) &&
            (identical(other.topUpReference, topUpReference) ||
                other.topUpReference == topUpReference));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      id,
      kind,
      amount,
      balanceAfter,
      createdAt,
      bookingReference,
      topUpReference,
    );
  }

  @override
  String toString() {
    return 'CreditEntry(id: $id, kind: $kind, amount: $amount, balanceAfter: $balanceAfter, createdAt: $createdAt, bookingReference: $bookingReference, topUpReference: $topUpReference)';
  }
}

/// @nodoc
abstract mixin class _$CreditEntryCopyWith<$Res>
    implements $CreditEntryCopyWith<$Res> {
  factory _$CreditEntryCopyWith(
    _CreditEntry value,
    $Res Function(_CreditEntry) _then,
  ) = __$CreditEntryCopyWithImpl;
  @override
  @useResult
  $Res call({
    int id,
    CreditEntryKind kind,
    int amount,
    int balanceAfter,
    DateTime createdAt,
    String bookingReference,
    String topUpReference,
  });
}

/// @nodoc
class __$CreditEntryCopyWithImpl<$Res> implements _$CreditEntryCopyWith<$Res> {
  __$CreditEntryCopyWithImpl(this._self, this._then);

  final _CreditEntry _self;
  final $Res Function(_CreditEntry) _then;

  /// Create a copy of CreditEntry
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? kind = null,
    Object? amount = null,
    Object? balanceAfter = null,
    Object? createdAt = null,
    Object? bookingReference = null,
    Object? topUpReference = null,
  }) {
    return _then(
      _CreditEntry(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        kind: null == kind
            ? _self.kind
            : kind // ignore: cast_nullable_to_non_nullable
                  as CreditEntryKind,
        amount: null == amount
            ? _self.amount
            : amount // ignore: cast_nullable_to_non_nullable
                  as int,
        balanceAfter: null == balanceAfter
            ? _self.balanceAfter
            : balanceAfter // ignore: cast_nullable_to_non_nullable
                  as int,
        createdAt: null == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        bookingReference: null == bookingReference
            ? _self.bookingReference
            : bookingReference // ignore: cast_nullable_to_non_nullable
                  as String,
        topUpReference: null == topUpReference
            ? _self.topUpReference
            : topUpReference // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
mixin _$CreditEntryPage {
  List<CreditEntry> get entries;
  int? get nextBefore;

  /// Create a copy of CreditEntryPage
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $CreditEntryPageCopyWith<CreditEntryPage> get copyWith =>
      _$CreditEntryPageCopyWithImpl<CreditEntryPage>(
        this as CreditEntryPage,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as CreditEntryPage;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is CreditEntryPage &&
            const DeepCollectionEquality().equals(
              other.entries,
              _this.entries,
            ) &&
            (identical(other.nextBefore, _this.nextBefore) ||
                other.nextBefore == _this.nextBefore));
  }

  @override
  int get hashCode {
    final _this = this as CreditEntryPage;
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_this.entries),
      _this.nextBefore,
    );
  }

  @override
  String toString() {
    final _this = this as CreditEntryPage;
    return 'CreditEntryPage(entries: ${_this.entries}, nextBefore: ${_this.nextBefore})';
  }
}

/// @nodoc
abstract mixin class $CreditEntryPageCopyWith<$Res> {
  factory $CreditEntryPageCopyWith(
    CreditEntryPage value,
    $Res Function(CreditEntryPage) _then,
  ) = _$CreditEntryPageCopyWithImpl;
  @useResult
  $Res call({List<CreditEntry> entries, int? nextBefore});
}

/// @nodoc
class _$CreditEntryPageCopyWithImpl<$Res>
    implements $CreditEntryPageCopyWith<$Res> {
  _$CreditEntryPageCopyWithImpl(this._self, this._then);

  final CreditEntryPage _self;
  final $Res Function(CreditEntryPage) _then;

  /// Create a copy of CreditEntryPage
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? entries = null, Object? nextBefore = freezed}) {
    return _then(
      CreditEntryPage(
        entries: null == entries
            ? _self.entries
            : entries // ignore: cast_nullable_to_non_nullable
                  as List<CreditEntry>,
        nextBefore: freezed == nextBefore
            ? _self.nextBefore
            : nextBefore // ignore: cast_nullable_to_non_nullable
                  as int?,
      ),
    );
  }
}

/// @nodoc

class _CreditEntryPage extends CreditEntryPage {
  const _CreditEntryPage({required List<CreditEntry> entries, this.nextBefore})
    : _entries = entries,
      super._();

  final List<CreditEntry> _entries;
  @override
  List<CreditEntry> get entries {
    if (_entries is EqualUnmodifiableListView) return _entries;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_entries);
  }

  @override
  final int? nextBefore;

  /// Create a copy of CreditEntryPage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$CreditEntryPageCopyWith<_CreditEntryPage> get copyWith =>
      __$CreditEntryPageCopyWithImpl<_CreditEntryPage>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _CreditEntryPage &&
            const DeepCollectionEquality().equals(other.entries, _entries) &&
            (identical(other.nextBefore, nextBefore) ||
                other.nextBefore == nextBefore));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_entries),
      nextBefore,
    );
  }

  @override
  String toString() {
    return 'CreditEntryPage(entries: $entries, nextBefore: $nextBefore)';
  }
}

/// @nodoc
abstract mixin class _$CreditEntryPageCopyWith<$Res>
    implements $CreditEntryPageCopyWith<$Res> {
  factory _$CreditEntryPageCopyWith(
    _CreditEntryPage value,
    $Res Function(_CreditEntryPage) _then,
  ) = __$CreditEntryPageCopyWithImpl;
  @override
  @useResult
  $Res call({List<CreditEntry> entries, int? nextBefore});
}

/// @nodoc
class __$CreditEntryPageCopyWithImpl<$Res>
    implements _$CreditEntryPageCopyWith<$Res> {
  __$CreditEntryPageCopyWithImpl(this._self, this._then);

  final _CreditEntryPage _self;
  final $Res Function(_CreditEntryPage) _then;

  /// Create a copy of CreditEntryPage
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({Object? entries = null, Object? nextBefore = freezed}) {
    return _then(
      _CreditEntryPage(
        entries: null == entries
            ? _self._entries
            : entries // ignore: cast_nullable_to_non_nullable
                  as List<CreditEntry>,
        nextBefore: freezed == nextBefore
            ? _self.nextBefore
            : nextBefore // ignore: cast_nullable_to_non_nullable
                  as int?,
      ),
    );
  }
}
