// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'document_upload_cubit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DocumentUploadState {
  DocumentUploadStatus get status;
  DriverDocument? get document;
  String? get message;
  DriverDocumentSummary get summary;
  bool get isLoadingSummary;
  bool get hasLoadedSummary;
  String? get summaryMessage;
  Map<int, Uint8List> get sentPhotos;
  int? get unavailablePhotoId;

  /// Create a copy of DocumentUploadState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DocumentUploadStateCopyWith<DocumentUploadState> get copyWith =>
      _$DocumentUploadStateCopyWithImpl<DocumentUploadState>(
        this as DocumentUploadState,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as DocumentUploadState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is DocumentUploadState &&
            (identical(other.status, _this.status) ||
                other.status == _this.status) &&
            (identical(other.document, _this.document) ||
                other.document == _this.document) &&
            (identical(other.message, _this.message) ||
                other.message == _this.message) &&
            (identical(other.summary, _this.summary) ||
                other.summary == _this.summary) &&
            (identical(other.isLoadingSummary, _this.isLoadingSummary) ||
                other.isLoadingSummary == _this.isLoadingSummary) &&
            (identical(other.hasLoadedSummary, _this.hasLoadedSummary) ||
                other.hasLoadedSummary == _this.hasLoadedSummary) &&
            (identical(other.summaryMessage, _this.summaryMessage) ||
                other.summaryMessage == _this.summaryMessage) &&
            const DeepCollectionEquality().equals(
              other.sentPhotos,
              _this.sentPhotos,
            ) &&
            (identical(other.unavailablePhotoId, _this.unavailablePhotoId) ||
                other.unavailablePhotoId == _this.unavailablePhotoId));
  }

  @override
  int get hashCode {
    final _this = this as DocumentUploadState;
    return Object.hash(
      runtimeType,
      _this.status,
      _this.document,
      _this.message,
      _this.summary,
      _this.isLoadingSummary,
      _this.hasLoadedSummary,
      _this.summaryMessage,
      const DeepCollectionEquality().hash(_this.sentPhotos),
      _this.unavailablePhotoId,
    );
  }

  @override
  String toString() {
    final _this = this as DocumentUploadState;
    return 'DocumentUploadState(status: ${_this.status}, document: ${_this.document}, message: ${_this.message}, summary: ${_this.summary}, isLoadingSummary: ${_this.isLoadingSummary}, hasLoadedSummary: ${_this.hasLoadedSummary}, summaryMessage: ${_this.summaryMessage}, sentPhotos: ${_this.sentPhotos}, unavailablePhotoId: ${_this.unavailablePhotoId})';
  }
}

/// @nodoc
abstract mixin class $DocumentUploadStateCopyWith<$Res> {
  factory $DocumentUploadStateCopyWith(
    DocumentUploadState value,
    $Res Function(DocumentUploadState) _then,
  ) = _$DocumentUploadStateCopyWithImpl;
  @useResult
  $Res call({
    DocumentUploadStatus status,
    DriverDocument? document,
    String? message,
    DriverDocumentSummary summary,
    bool isLoadingSummary,
    bool hasLoadedSummary,
    String? summaryMessage,
    Map<int, Uint8List> sentPhotos,
    int? unavailablePhotoId,
  });

  $DriverDocumentCopyWith<$Res>? get document;
  $DriverDocumentSummaryCopyWith<$Res> get summary;
}

/// @nodoc
class _$DocumentUploadStateCopyWithImpl<$Res>
    implements $DocumentUploadStateCopyWith<$Res> {
  _$DocumentUploadStateCopyWithImpl(this._self, this._then);

  final DocumentUploadState _self;
  final $Res Function(DocumentUploadState) _then;

  /// Create a copy of DocumentUploadState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? status = null,
    Object? document = freezed,
    Object? message = freezed,
    Object? summary = null,
    Object? isLoadingSummary = null,
    Object? hasLoadedSummary = null,
    Object? summaryMessage = freezed,
    Object? sentPhotos = null,
    Object? unavailablePhotoId = freezed,
  }) {
    return _then(
      DocumentUploadState(
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as DocumentUploadStatus,
        document: freezed == document
            ? _self.document
            : document // ignore: cast_nullable_to_non_nullable
                  as DriverDocument?,
        message: freezed == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String?,
        summary: null == summary
            ? _self.summary
            : summary // ignore: cast_nullable_to_non_nullable
                  as DriverDocumentSummary,
        isLoadingSummary: null == isLoadingSummary
            ? _self.isLoadingSummary
            : isLoadingSummary // ignore: cast_nullable_to_non_nullable
                  as bool,
        hasLoadedSummary: null == hasLoadedSummary
            ? _self.hasLoadedSummary
            : hasLoadedSummary // ignore: cast_nullable_to_non_nullable
                  as bool,
        summaryMessage: freezed == summaryMessage
            ? _self.summaryMessage
            : summaryMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        sentPhotos: null == sentPhotos
            ? _self.sentPhotos
            : sentPhotos // ignore: cast_nullable_to_non_nullable
                  as Map<int, Uint8List>,
        unavailablePhotoId: freezed == unavailablePhotoId
            ? _self.unavailablePhotoId
            : unavailablePhotoId // ignore: cast_nullable_to_non_nullable
                  as int?,
      ),
    );
  }

  /// Create a copy of DocumentUploadState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $DriverDocumentCopyWith<$Res>? get document {
    if (_self.document == null) {
      return null;
    }

    return $DriverDocumentCopyWith<$Res>(_self.document!, (value) {
      return _then(_self.copyWith(document: value));
    });
  }

  /// Create a copy of DocumentUploadState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $DriverDocumentSummaryCopyWith<$Res> get summary {
    return $DriverDocumentSummaryCopyWith<$Res>(_self.summary, (value) {
      return _then(_self.copyWith(summary: value));
    });
  }
}

/// @nodoc

class _DocumentUploadState extends DocumentUploadState {
  const _DocumentUploadState({
    this.status = DocumentUploadStatus.idle,
    this.document,
    this.message,
    this.summary = const DriverDocumentSummary(
      <DriverDocumentType, DriverDocument>{},
    ),
    this.isLoadingSummary = false,
    this.hasLoadedSummary = false,
    this.summaryMessage,
    Map<int, Uint8List> sentPhotos = const <int, Uint8List>{},
    this.unavailablePhotoId,
  }) : _sentPhotos = sentPhotos,
       super._();

  @override
  @JsonKey()
  final DocumentUploadStatus status;
  @override
  final DriverDocument? document;
  @override
  final String? message;
  @override
  @JsonKey()
  final DriverDocumentSummary summary;
  @override
  @JsonKey()
  final bool isLoadingSummary;
  @override
  @JsonKey()
  final bool hasLoadedSummary;
  @override
  final String? summaryMessage;
  final Map<int, Uint8List> _sentPhotos;
  @override
  @JsonKey()
  Map<int, Uint8List> get sentPhotos {
    if (_sentPhotos is EqualUnmodifiableMapView) return _sentPhotos;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_sentPhotos);
  }

  @override
  final int? unavailablePhotoId;

  /// Create a copy of DocumentUploadState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$DocumentUploadStateCopyWith<_DocumentUploadState> get copyWith =>
      __$DocumentUploadStateCopyWithImpl<_DocumentUploadState>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _DocumentUploadState &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.document, document) ||
                other.document == document) &&
            (identical(other.message, message) || other.message == message) &&
            (identical(other.summary, summary) || other.summary == summary) &&
            (identical(other.isLoadingSummary, isLoadingSummary) ||
                other.isLoadingSummary == isLoadingSummary) &&
            (identical(other.hasLoadedSummary, hasLoadedSummary) ||
                other.hasLoadedSummary == hasLoadedSummary) &&
            (identical(other.summaryMessage, summaryMessage) ||
                other.summaryMessage == summaryMessage) &&
            const DeepCollectionEquality().equals(
              other.sentPhotos,
              _sentPhotos,
            ) &&
            (identical(other.unavailablePhotoId, unavailablePhotoId) ||
                other.unavailablePhotoId == unavailablePhotoId));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      status,
      document,
      message,
      summary,
      isLoadingSummary,
      hasLoadedSummary,
      summaryMessage,
      const DeepCollectionEquality().hash(_sentPhotos),
      unavailablePhotoId,
    );
  }

  @override
  String toString() {
    return 'DocumentUploadState(status: $status, document: $document, message: $message, summary: $summary, isLoadingSummary: $isLoadingSummary, hasLoadedSummary: $hasLoadedSummary, summaryMessage: $summaryMessage, sentPhotos: $sentPhotos, unavailablePhotoId: $unavailablePhotoId)';
  }
}

/// @nodoc
abstract mixin class _$DocumentUploadStateCopyWith<$Res>
    implements $DocumentUploadStateCopyWith<$Res> {
  factory _$DocumentUploadStateCopyWith(
    _DocumentUploadState value,
    $Res Function(_DocumentUploadState) _then,
  ) = __$DocumentUploadStateCopyWithImpl;
  @override
  @useResult
  $Res call({
    DocumentUploadStatus status,
    DriverDocument? document,
    String? message,
    DriverDocumentSummary summary,
    bool isLoadingSummary,
    bool hasLoadedSummary,
    String? summaryMessage,
    Map<int, Uint8List> sentPhotos,
    int? unavailablePhotoId,
  });

  @override
  $DriverDocumentCopyWith<$Res>? get document;
  @override
  $DriverDocumentSummaryCopyWith<$Res> get summary;
}

/// @nodoc
class __$DocumentUploadStateCopyWithImpl<$Res>
    implements _$DocumentUploadStateCopyWith<$Res> {
  __$DocumentUploadStateCopyWithImpl(this._self, this._then);

  final _DocumentUploadState _self;
  final $Res Function(_DocumentUploadState) _then;

  /// Create a copy of DocumentUploadState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? status = null,
    Object? document = freezed,
    Object? message = freezed,
    Object? summary = null,
    Object? isLoadingSummary = null,
    Object? hasLoadedSummary = null,
    Object? summaryMessage = freezed,
    Object? sentPhotos = null,
    Object? unavailablePhotoId = freezed,
  }) {
    return _then(
      _DocumentUploadState(
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as DocumentUploadStatus,
        document: freezed == document
            ? _self.document
            : document // ignore: cast_nullable_to_non_nullable
                  as DriverDocument?,
        message: freezed == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String?,
        summary: null == summary
            ? _self.summary
            : summary // ignore: cast_nullable_to_non_nullable
                  as DriverDocumentSummary,
        isLoadingSummary: null == isLoadingSummary
            ? _self.isLoadingSummary
            : isLoadingSummary // ignore: cast_nullable_to_non_nullable
                  as bool,
        hasLoadedSummary: null == hasLoadedSummary
            ? _self.hasLoadedSummary
            : hasLoadedSummary // ignore: cast_nullable_to_non_nullable
                  as bool,
        summaryMessage: freezed == summaryMessage
            ? _self.summaryMessage
            : summaryMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        sentPhotos: null == sentPhotos
            ? _self._sentPhotos
            : sentPhotos // ignore: cast_nullable_to_non_nullable
                  as Map<int, Uint8List>,
        unavailablePhotoId: freezed == unavailablePhotoId
            ? _self.unavailablePhotoId
            : unavailablePhotoId // ignore: cast_nullable_to_non_nullable
                  as int?,
      ),
    );
  }

  /// Create a copy of DocumentUploadState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $DriverDocumentCopyWith<$Res>? get document {
    if (_self.document == null) {
      return null;
    }

    return $DriverDocumentCopyWith<$Res>(_self.document!, (value) {
      return _then(_self.copyWith(document: value));
    });
  }

  /// Create a copy of DocumentUploadState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $DriverDocumentSummaryCopyWith<$Res> get summary {
    return $DriverDocumentSummaryCopyWith<$Res>(_self.summary, (value) {
      return _then(_self.copyWith(summary: value));
    });
  }
}
