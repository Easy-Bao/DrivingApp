// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'driver_document.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DriverDocument {
  @JsonKey(fromJson: _id)
  int get id;
  @JsonKey(readValue: _readType, fromJson: _type)
  DriverDocumentType get type;
  @JsonKey(fromJson: DriverDocumentStatusValues.parse)
  DriverDocumentStatus get status;
  @JsonKey(readValue: _readContentType, fromJson: _text)
  String get contentType;
  @JsonKey(readValue: _readRejectionReason, fromJson: _trimmedText)
  String get rejectionReason;
  @JsonKey(readValue: _readExpiresOn, fromJson: _expiresOn)
  String? get expiresOn;

  /// Create a copy of DriverDocument
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DriverDocumentCopyWith<DriverDocument> get copyWith =>
      _$DriverDocumentCopyWithImpl<DriverDocument>(
        this as DriverDocument,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as DriverDocument;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is DriverDocument &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.type, _this.type) || other.type == _this.type) &&
            (identical(other.status, _this.status) ||
                other.status == _this.status) &&
            (identical(other.contentType, _this.contentType) ||
                other.contentType == _this.contentType) &&
            (identical(other.rejectionReason, _this.rejectionReason) ||
                other.rejectionReason == _this.rejectionReason) &&
            (identical(other.expiresOn, _this.expiresOn) ||
                other.expiresOn == _this.expiresOn));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as DriverDocument;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.type,
      _this.status,
      _this.contentType,
      _this.rejectionReason,
      _this.expiresOn,
    );
  }

  @override
  String toString() {
    final _this = this as DriverDocument;
    return 'DriverDocument(id: ${_this.id}, type: ${_this.type}, status: ${_this.status}, contentType: ${_this.contentType}, rejectionReason: ${_this.rejectionReason}, expiresOn: ${_this.expiresOn})';
  }
}

/// @nodoc
abstract mixin class $DriverDocumentCopyWith<$Res> {
  factory $DriverDocumentCopyWith(
    DriverDocument value,
    $Res Function(DriverDocument) _then,
  ) = _$DriverDocumentCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(fromJson: _id) int id,
    @JsonKey(readValue: _readType, fromJson: _type) DriverDocumentType type,
    @JsonKey(fromJson: DriverDocumentStatusValues.parse)
    DriverDocumentStatus status,
    @JsonKey(readValue: _readContentType, fromJson: _text) String contentType,
    @JsonKey(readValue: _readRejectionReason, fromJson: _trimmedText)
    String rejectionReason,
    @JsonKey(readValue: _readExpiresOn, fromJson: _expiresOn) String? expiresOn,
  });
}

/// @nodoc
class _$DriverDocumentCopyWithImpl<$Res>
    implements $DriverDocumentCopyWith<$Res> {
  _$DriverDocumentCopyWithImpl(this._self, this._then);

  final DriverDocument _self;
  final $Res Function(DriverDocument) _then;

  /// Create a copy of DriverDocument
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? type = null,
    Object? status = null,
    Object? contentType = null,
    Object? rejectionReason = null,
    Object? expiresOn = freezed,
  }) {
    return _then(
      DriverDocument(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        type: null == type
            ? _self.type
            : type // ignore: cast_nullable_to_non_nullable
                  as DriverDocumentType,
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as DriverDocumentStatus,
        contentType: null == contentType
            ? _self.contentType
            : contentType // ignore: cast_nullable_to_non_nullable
                  as String,
        rejectionReason: null == rejectionReason
            ? _self.rejectionReason
            : rejectionReason // ignore: cast_nullable_to_non_nullable
                  as String,
        expiresOn: freezed == expiresOn
            ? _self.expiresOn
            : expiresOn // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable(createToJson: false)
class _DriverDocument extends DriverDocument {
  const _DriverDocument({
    @JsonKey(fromJson: _id) required this.id,
    @JsonKey(readValue: _readType, fromJson: _type) required this.type,
    @JsonKey(fromJson: DriverDocumentStatusValues.parse) required this.status,
    @JsonKey(readValue: _readContentType, fromJson: _text)
    required this.contentType,
    @JsonKey(readValue: _readRejectionReason, fromJson: _trimmedText)
    this.rejectionReason = '',
    @JsonKey(readValue: _readExpiresOn, fromJson: _expiresOn) this.expiresOn,
  }) : super._();
  factory _DriverDocument.fromJson(Map<String, dynamic> json) =>
      _$DriverDocumentFromJson(json);

  @override
  @JsonKey(fromJson: _id)
  final int id;
  @override
  @JsonKey(readValue: _readType, fromJson: _type)
  final DriverDocumentType type;
  @override
  @JsonKey(fromJson: DriverDocumentStatusValues.parse)
  final DriverDocumentStatus status;
  @override
  @JsonKey(readValue: _readContentType, fromJson: _text)
  final String contentType;
  @override
  @JsonKey(readValue: _readRejectionReason, fromJson: _trimmedText)
  final String rejectionReason;
  @override
  @JsonKey(readValue: _readExpiresOn, fromJson: _expiresOn)
  final String? expiresOn;

  /// Create a copy of DriverDocument
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$DriverDocumentCopyWith<_DriverDocument> get copyWith =>
      __$DriverDocumentCopyWithImpl<_DriverDocument>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _DriverDocument &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.contentType, contentType) ||
                other.contentType == contentType) &&
            (identical(other.rejectionReason, rejectionReason) ||
                other.rejectionReason == rejectionReason) &&
            (identical(other.expiresOn, expiresOn) ||
                other.expiresOn == expiresOn));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      id,
      type,
      status,
      contentType,
      rejectionReason,
      expiresOn,
    );
  }

  @override
  String toString() {
    return 'DriverDocument(id: $id, type: $type, status: $status, contentType: $contentType, rejectionReason: $rejectionReason, expiresOn: $expiresOn)';
  }
}

/// @nodoc
abstract mixin class _$DriverDocumentCopyWith<$Res>
    implements $DriverDocumentCopyWith<$Res> {
  factory _$DriverDocumentCopyWith(
    _DriverDocument value,
    $Res Function(_DriverDocument) _then,
  ) = __$DriverDocumentCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(fromJson: _id) int id,
    @JsonKey(readValue: _readType, fromJson: _type) DriverDocumentType type,
    @JsonKey(fromJson: DriverDocumentStatusValues.parse)
    DriverDocumentStatus status,
    @JsonKey(readValue: _readContentType, fromJson: _text) String contentType,
    @JsonKey(readValue: _readRejectionReason, fromJson: _trimmedText)
    String rejectionReason,
    @JsonKey(readValue: _readExpiresOn, fromJson: _expiresOn) String? expiresOn,
  });
}

/// @nodoc
class __$DriverDocumentCopyWithImpl<$Res>
    implements _$DriverDocumentCopyWith<$Res> {
  __$DriverDocumentCopyWithImpl(this._self, this._then);

  final _DriverDocument _self;
  final $Res Function(_DriverDocument) _then;

  /// Create a copy of DriverDocument
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? type = null,
    Object? status = null,
    Object? contentType = null,
    Object? rejectionReason = null,
    Object? expiresOn = freezed,
  }) {
    return _then(
      _DriverDocument(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        type: null == type
            ? _self.type
            : type // ignore: cast_nullable_to_non_nullable
                  as DriverDocumentType,
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as DriverDocumentStatus,
        contentType: null == contentType
            ? _self.contentType
            : contentType // ignore: cast_nullable_to_non_nullable
                  as String,
        rejectionReason: null == rejectionReason
            ? _self.rejectionReason
            : rejectionReason // ignore: cast_nullable_to_non_nullable
                  as String,
        expiresOn: freezed == expiresOn
            ? _self.expiresOn
            : expiresOn // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
mixin _$DriverDocumentSummary {
  Map<DriverDocumentType, DriverDocument> get latest;
  bool get verified;
  bool get canGoOnline;

  /// Create a copy of DriverDocumentSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DriverDocumentSummaryCopyWith<DriverDocumentSummary> get copyWith =>
      _$DriverDocumentSummaryCopyWithImpl<DriverDocumentSummary>(
        this as DriverDocumentSummary,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as DriverDocumentSummary;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is DriverDocumentSummary &&
            const DeepCollectionEquality().equals(other.latest, _this.latest) &&
            (identical(other.verified, _this.verified) ||
                other.verified == _this.verified) &&
            (identical(other.canGoOnline, _this.canGoOnline) ||
                other.canGoOnline == _this.canGoOnline));
  }

  @override
  int get hashCode {
    final _this = this as DriverDocumentSummary;
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_this.latest),
      _this.verified,
      _this.canGoOnline,
    );
  }

  @override
  String toString() {
    final _this = this as DriverDocumentSummary;
    return 'DriverDocumentSummary(latest: ${_this.latest}, verified: ${_this.verified}, canGoOnline: ${_this.canGoOnline})';
  }
}

/// @nodoc
abstract mixin class $DriverDocumentSummaryCopyWith<$Res> {
  factory $DriverDocumentSummaryCopyWith(
    DriverDocumentSummary value,
    $Res Function(DriverDocumentSummary) _then,
  ) = _$DriverDocumentSummaryCopyWithImpl;
  @useResult
  $Res call({
    Map<DriverDocumentType, DriverDocument> latest,
    bool verified,
    bool canGoOnline,
  });
}

/// @nodoc
class _$DriverDocumentSummaryCopyWithImpl<$Res>
    implements $DriverDocumentSummaryCopyWith<$Res> {
  _$DriverDocumentSummaryCopyWithImpl(this._self, this._then);

  final DriverDocumentSummary _self;
  final $Res Function(DriverDocumentSummary) _then;

  /// Create a copy of DriverDocumentSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? latest = null,
    Object? verified = null,
    Object? canGoOnline = null,
  }) {
    return _then(
      DriverDocumentSummary(
        null == latest
            ? _self.latest
            : latest // ignore: cast_nullable_to_non_nullable
                  as Map<DriverDocumentType, DriverDocument>,
        verified: null == verified
            ? _self.verified
            : verified // ignore: cast_nullable_to_non_nullable
                  as bool,
        canGoOnline: null == canGoOnline
            ? _self.canGoOnline
            : canGoOnline // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

class _DriverDocumentSummary extends DriverDocumentSummary {
  const _DriverDocumentSummary(
    Map<DriverDocumentType, DriverDocument> latest, {
    this.verified = false,
    this.canGoOnline = false,
  }) : _latest = latest,
       super._();

  final Map<DriverDocumentType, DriverDocument> _latest;
  @override
  Map<DriverDocumentType, DriverDocument> get latest {
    if (_latest is EqualUnmodifiableMapView) return _latest;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_latest);
  }

  @override
  @JsonKey()
  final bool verified;
  @override
  @JsonKey()
  final bool canGoOnline;

  /// Create a copy of DriverDocumentSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$DriverDocumentSummaryCopyWith<_DriverDocumentSummary> get copyWith =>
      __$DriverDocumentSummaryCopyWithImpl<_DriverDocumentSummary>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _DriverDocumentSummary &&
            const DeepCollectionEquality().equals(other.latest, _latest) &&
            (identical(other.verified, verified) ||
                other.verified == verified) &&
            (identical(other.canGoOnline, canGoOnline) ||
                other.canGoOnline == canGoOnline));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_latest),
      verified,
      canGoOnline,
    );
  }

  @override
  String toString() {
    return 'DriverDocumentSummary(latest: $latest, verified: $verified, canGoOnline: $canGoOnline)';
  }
}

/// @nodoc
abstract mixin class _$DriverDocumentSummaryCopyWith<$Res>
    implements $DriverDocumentSummaryCopyWith<$Res> {
  factory _$DriverDocumentSummaryCopyWith(
    _DriverDocumentSummary value,
    $Res Function(_DriverDocumentSummary) _then,
  ) = __$DriverDocumentSummaryCopyWithImpl;
  @override
  @useResult
  $Res call({
    Map<DriverDocumentType, DriverDocument> latest,
    bool verified,
    bool canGoOnline,
  });
}

/// @nodoc
class __$DriverDocumentSummaryCopyWithImpl<$Res>
    implements _$DriverDocumentSummaryCopyWith<$Res> {
  __$DriverDocumentSummaryCopyWithImpl(this._self, this._then);

  final _DriverDocumentSummary _self;
  final $Res Function(_DriverDocumentSummary) _then;

  /// Create a copy of DriverDocumentSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? latest = null,
    Object? verified = null,
    Object? canGoOnline = null,
  }) {
    return _then(
      _DriverDocumentSummary(
        null == latest
            ? _self._latest
            : latest // ignore: cast_nullable_to_non_nullable
                  as Map<DriverDocumentType, DriverDocument>,
        verified: null == verified
            ? _self.verified
            : verified // ignore: cast_nullable_to_non_nullable
                  as bool,
        canGoOnline: null == canGoOnline
            ? _self.canGoOnline
            : canGoOnline // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}
