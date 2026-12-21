// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'lost_item_report.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$LostItemReport {
  @JsonKey(fromJson: _text)
  String get id;
  @JsonKey(fromJson: _trimmedText)
  String get description;
  @JsonKey(fromJson: _status)
  LostItemStatus get status;
  @JsonKey(name: 'driver_note', fromJson: _trimmedText)
  String get driverNote;

  /// Create a copy of LostItemReport
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $LostItemReportCopyWith<LostItemReport> get copyWith =>
      _$LostItemReportCopyWithImpl<LostItemReport>(
        this as LostItemReport,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as LostItemReport;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is LostItemReport &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.description, _this.description) ||
                other.description == _this.description) &&
            (identical(other.status, _this.status) ||
                other.status == _this.status) &&
            (identical(other.driverNote, _this.driverNote) ||
                other.driverNote == _this.driverNote));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    final _this = this as LostItemReport;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.description,
      _this.status,
      _this.driverNote,
    );
  }

  @override
  String toString() {
    final _this = this as LostItemReport;
    return 'LostItemReport(id: ${_this.id}, description: ${_this.description}, status: ${_this.status}, driverNote: ${_this.driverNote})';
  }
}

/// @nodoc
abstract mixin class $LostItemReportCopyWith<$Res> {
  factory $LostItemReportCopyWith(
    LostItemReport value,
    $Res Function(LostItemReport) _then,
  ) = _$LostItemReportCopyWithImpl;
  @useResult
  $Res call({
    @JsonKey(fromJson: _text) String id,
    @JsonKey(fromJson: _trimmedText) String description,
    @JsonKey(fromJson: _status) LostItemStatus status,
    @JsonKey(name: 'driver_note', fromJson: _trimmedText) String driverNote,
  });
}

/// @nodoc
class _$LostItemReportCopyWithImpl<$Res>
    implements $LostItemReportCopyWith<$Res> {
  _$LostItemReportCopyWithImpl(this._self, this._then);

  final LostItemReport _self;
  final $Res Function(LostItemReport) _then;

  /// Create a copy of LostItemReport
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? description = null,
    Object? status = null,
    Object? driverNote = null,
  }) {
    return _then(
      LostItemReport(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        description: null == description
            ? _self.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as LostItemStatus,
        driverNote: null == driverNote
            ? _self.driverNote
            : driverNote // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable(createToJson: false)
class _LostItemReport implements LostItemReport {
  const _LostItemReport({
    @JsonKey(fromJson: _text) required this.id,
    @JsonKey(fromJson: _trimmedText) required this.description,
    @JsonKey(fromJson: _status) required this.status,
    @JsonKey(name: 'driver_note', fromJson: _trimmedText) this.driverNote = '',
  });
  factory _LostItemReport.fromJson(Map<String, dynamic> json) =>
      _$LostItemReportFromJson(json);

  @override
  @JsonKey(fromJson: _text)
  final String id;
  @override
  @JsonKey(fromJson: _trimmedText)
  final String description;
  @override
  @JsonKey(fromJson: _status)
  final LostItemStatus status;
  @override
  @JsonKey(name: 'driver_note', fromJson: _trimmedText)
  final String driverNote;

  /// Create a copy of LostItemReport
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$LostItemReportCopyWith<_LostItemReport> get copyWith =>
      __$LostItemReportCopyWithImpl<_LostItemReport>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _LostItemReport &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.driverNote, driverNote) ||
                other.driverNote == driverNote));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode {
    return Object.hash(runtimeType, id, description, status, driverNote);
  }

  @override
  String toString() {
    return 'LostItemReport(id: $id, description: $description, status: $status, driverNote: $driverNote)';
  }
}

/// @nodoc
abstract mixin class _$LostItemReportCopyWith<$Res>
    implements $LostItemReportCopyWith<$Res> {
  factory _$LostItemReportCopyWith(
    _LostItemReport value,
    $Res Function(_LostItemReport) _then,
  ) = __$LostItemReportCopyWithImpl;
  @override
  @useResult
  $Res call({
    @JsonKey(fromJson: _text) String id,
    @JsonKey(fromJson: _trimmedText) String description,
    @JsonKey(fromJson: _status) LostItemStatus status,
    @JsonKey(name: 'driver_note', fromJson: _trimmedText) String driverNote,
  });
}

/// @nodoc
class __$LostItemReportCopyWithImpl<$Res>
    implements _$LostItemReportCopyWith<$Res> {
  __$LostItemReportCopyWithImpl(this._self, this._then);

  final _LostItemReport _self;
  final $Res Function(_LostItemReport) _then;

  /// Create a copy of LostItemReport
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? description = null,
    Object? status = null,
    Object? driverNote = null,
  }) {
    return _then(
      _LostItemReport(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        description: null == description
            ? _self.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as LostItemStatus,
        driverNote: null == driverNote
            ? _self.driverNote
            : driverNote // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}
