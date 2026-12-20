// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'request_metrics.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$HttpRequestMetric {
  String get method;
  String get path;
  int get count;
  int get successCount;
  int get failureCount;
  int get cancelledCount;
  int get retryCount;
  int get requestBytes;
  int get requestByteSamples;
  int get responseBytes;
  int get responseByteSamples;
  int get totalDurationMicroseconds;
  int get maxDurationMicroseconds;
  Map<int, int> get statusCodes;

  /// Create a copy of HttpRequestMetric
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $HttpRequestMetricCopyWith<HttpRequestMetric> get copyWith =>
      _$HttpRequestMetricCopyWithImpl<HttpRequestMetric>(
        this as HttpRequestMetric,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as HttpRequestMetric;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is HttpRequestMetric &&
            (identical(other.method, _this.method) ||
                other.method == _this.method) &&
            (identical(other.path, _this.path) || other.path == _this.path) &&
            (identical(other.count, _this.count) ||
                other.count == _this.count) &&
            (identical(other.successCount, _this.successCount) ||
                other.successCount == _this.successCount) &&
            (identical(other.failureCount, _this.failureCount) ||
                other.failureCount == _this.failureCount) &&
            (identical(other.cancelledCount, _this.cancelledCount) ||
                other.cancelledCount == _this.cancelledCount) &&
            (identical(other.retryCount, _this.retryCount) ||
                other.retryCount == _this.retryCount) &&
            (identical(other.requestBytes, _this.requestBytes) ||
                other.requestBytes == _this.requestBytes) &&
            (identical(other.requestByteSamples, _this.requestByteSamples) ||
                other.requestByteSamples == _this.requestByteSamples) &&
            (identical(other.responseBytes, _this.responseBytes) ||
                other.responseBytes == _this.responseBytes) &&
            (identical(other.responseByteSamples, _this.responseByteSamples) ||
                other.responseByteSamples == _this.responseByteSamples) &&
            (identical(
                  other.totalDurationMicroseconds,
                  _this.totalDurationMicroseconds,
                ) ||
                other.totalDurationMicroseconds ==
                    _this.totalDurationMicroseconds) &&
            (identical(
                  other.maxDurationMicroseconds,
                  _this.maxDurationMicroseconds,
                ) ||
                other.maxDurationMicroseconds ==
                    _this.maxDurationMicroseconds) &&
            const DeepCollectionEquality().equals(
              other.statusCodes,
              _this.statusCodes,
            ));
  }

  @override
  int get hashCode {
    final _this = this as HttpRequestMetric;
    return Object.hash(
      runtimeType,
      _this.method,
      _this.path,
      _this.count,
      _this.successCount,
      _this.failureCount,
      _this.cancelledCount,
      _this.retryCount,
      _this.requestBytes,
      _this.requestByteSamples,
      _this.responseBytes,
      _this.responseByteSamples,
      _this.totalDurationMicroseconds,
      _this.maxDurationMicroseconds,
      const DeepCollectionEquality().hash(_this.statusCodes),
    );
  }

  @override
  String toString() {
    final _this = this as HttpRequestMetric;
    return 'HttpRequestMetric(method: ${_this.method}, path: ${_this.path}, count: ${_this.count}, successCount: ${_this.successCount}, failureCount: ${_this.failureCount}, cancelledCount: ${_this.cancelledCount}, retryCount: ${_this.retryCount}, requestBytes: ${_this.requestBytes}, requestByteSamples: ${_this.requestByteSamples}, responseBytes: ${_this.responseBytes}, responseByteSamples: ${_this.responseByteSamples}, totalDurationMicroseconds: ${_this.totalDurationMicroseconds}, maxDurationMicroseconds: ${_this.maxDurationMicroseconds}, statusCodes: ${_this.statusCodes})';
  }
}

/// @nodoc
abstract mixin class $HttpRequestMetricCopyWith<$Res> {
  factory $HttpRequestMetricCopyWith(
    HttpRequestMetric value,
    $Res Function(HttpRequestMetric) _then,
  ) = _$HttpRequestMetricCopyWithImpl;
  @useResult
  $Res call({
    String method,
    String path,
    int count,
    int successCount,
    int failureCount,
    int cancelledCount,
    int retryCount,
    int requestBytes,
    int requestByteSamples,
    int responseBytes,
    int responseByteSamples,
    int totalDurationMicroseconds,
    int maxDurationMicroseconds,
    Map<int, int> statusCodes,
  });
}

/// @nodoc
class _$HttpRequestMetricCopyWithImpl<$Res>
    implements $HttpRequestMetricCopyWith<$Res> {
  _$HttpRequestMetricCopyWithImpl(this._self, this._then);

  final HttpRequestMetric _self;
  final $Res Function(HttpRequestMetric) _then;

  /// Create a copy of HttpRequestMetric
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? method = null,
    Object? path = null,
    Object? count = null,
    Object? successCount = null,
    Object? failureCount = null,
    Object? cancelledCount = null,
    Object? retryCount = null,
    Object? requestBytes = null,
    Object? requestByteSamples = null,
    Object? responseBytes = null,
    Object? responseByteSamples = null,
    Object? totalDurationMicroseconds = null,
    Object? maxDurationMicroseconds = null,
    Object? statusCodes = null,
  }) {
    return _then(
      HttpRequestMetric(
        method: null == method
            ? _self.method
            : method // ignore: cast_nullable_to_non_nullable
                  as String,
        path: null == path
            ? _self.path
            : path // ignore: cast_nullable_to_non_nullable
                  as String,
        count: null == count
            ? _self.count
            : count // ignore: cast_nullable_to_non_nullable
                  as int,
        successCount: null == successCount
            ? _self.successCount
            : successCount // ignore: cast_nullable_to_non_nullable
                  as int,
        failureCount: null == failureCount
            ? _self.failureCount
            : failureCount // ignore: cast_nullable_to_non_nullable
                  as int,
        cancelledCount: null == cancelledCount
            ? _self.cancelledCount
            : cancelledCount // ignore: cast_nullable_to_non_nullable
                  as int,
        retryCount: null == retryCount
            ? _self.retryCount
            : retryCount // ignore: cast_nullable_to_non_nullable
                  as int,
        requestBytes: null == requestBytes
            ? _self.requestBytes
            : requestBytes // ignore: cast_nullable_to_non_nullable
                  as int,
        requestByteSamples: null == requestByteSamples
            ? _self.requestByteSamples
            : requestByteSamples // ignore: cast_nullable_to_non_nullable
                  as int,
        responseBytes: null == responseBytes
            ? _self.responseBytes
            : responseBytes // ignore: cast_nullable_to_non_nullable
                  as int,
        responseByteSamples: null == responseByteSamples
            ? _self.responseByteSamples
            : responseByteSamples // ignore: cast_nullable_to_non_nullable
                  as int,
        totalDurationMicroseconds: null == totalDurationMicroseconds
            ? _self.totalDurationMicroseconds
            : totalDurationMicroseconds // ignore: cast_nullable_to_non_nullable
                  as int,
        maxDurationMicroseconds: null == maxDurationMicroseconds
            ? _self.maxDurationMicroseconds
            : maxDurationMicroseconds // ignore: cast_nullable_to_non_nullable
                  as int,
        statusCodes: null == statusCodes
            ? _self.statusCodes
            : statusCodes // ignore: cast_nullable_to_non_nullable
                  as Map<int, int>,
      ),
    );
  }
}

/// @nodoc

class _HttpRequestMetric implements HttpRequestMetric {
  const _HttpRequestMetric({
    required this.method,
    required this.path,
    required this.count,
    this.successCount = 0,
    this.failureCount = 0,
    this.cancelledCount = 0,
    this.retryCount = 0,
    this.requestBytes = 0,
    this.requestByteSamples = 0,
    this.responseBytes = 0,
    this.responseByteSamples = 0,
    this.totalDurationMicroseconds = 0,
    this.maxDurationMicroseconds = 0,
    Map<int, int> statusCodes = const {},
  }) : _statusCodes = statusCodes;

  @override
  final String method;
  @override
  final String path;
  @override
  final int count;
  @override
  @JsonKey()
  final int successCount;
  @override
  @JsonKey()
  final int failureCount;
  @override
  @JsonKey()
  final int cancelledCount;
  @override
  @JsonKey()
  final int retryCount;
  @override
  @JsonKey()
  final int requestBytes;
  @override
  @JsonKey()
  final int requestByteSamples;
  @override
  @JsonKey()
  final int responseBytes;
  @override
  @JsonKey()
  final int responseByteSamples;
  @override
  @JsonKey()
  final int totalDurationMicroseconds;
  @override
  @JsonKey()
  final int maxDurationMicroseconds;
  final Map<int, int> _statusCodes;
  @override
  @JsonKey()
  Map<int, int> get statusCodes {
    if (_statusCodes is EqualUnmodifiableMapView) return _statusCodes;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_statusCodes);
  }

  /// Create a copy of HttpRequestMetric
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$HttpRequestMetricCopyWith<_HttpRequestMetric> get copyWith =>
      __$HttpRequestMetricCopyWithImpl<_HttpRequestMetric>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _HttpRequestMetric &&
            (identical(other.method, method) || other.method == method) &&
            (identical(other.path, path) || other.path == path) &&
            (identical(other.count, count) || other.count == count) &&
            (identical(other.successCount, successCount) ||
                other.successCount == successCount) &&
            (identical(other.failureCount, failureCount) ||
                other.failureCount == failureCount) &&
            (identical(other.cancelledCount, cancelledCount) ||
                other.cancelledCount == cancelledCount) &&
            (identical(other.retryCount, retryCount) ||
                other.retryCount == retryCount) &&
            (identical(other.requestBytes, requestBytes) ||
                other.requestBytes == requestBytes) &&
            (identical(other.requestByteSamples, requestByteSamples) ||
                other.requestByteSamples == requestByteSamples) &&
            (identical(other.responseBytes, responseBytes) ||
                other.responseBytes == responseBytes) &&
            (identical(other.responseByteSamples, responseByteSamples) ||
                other.responseByteSamples == responseByteSamples) &&
            (identical(
                  other.totalDurationMicroseconds,
                  totalDurationMicroseconds,
                ) ||
                other.totalDurationMicroseconds == totalDurationMicroseconds) &&
            (identical(
                  other.maxDurationMicroseconds,
                  maxDurationMicroseconds,
                ) ||
                other.maxDurationMicroseconds == maxDurationMicroseconds) &&
            const DeepCollectionEquality().equals(
              other.statusCodes,
              _statusCodes,
            ));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      method,
      path,
      count,
      successCount,
      failureCount,
      cancelledCount,
      retryCount,
      requestBytes,
      requestByteSamples,
      responseBytes,
      responseByteSamples,
      totalDurationMicroseconds,
      maxDurationMicroseconds,
      const DeepCollectionEquality().hash(_statusCodes),
    );
  }

  @override
  String toString() {
    return 'HttpRequestMetric(method: $method, path: $path, count: $count, successCount: $successCount, failureCount: $failureCount, cancelledCount: $cancelledCount, retryCount: $retryCount, requestBytes: $requestBytes, requestByteSamples: $requestByteSamples, responseBytes: $responseBytes, responseByteSamples: $responseByteSamples, totalDurationMicroseconds: $totalDurationMicroseconds, maxDurationMicroseconds: $maxDurationMicroseconds, statusCodes: $statusCodes)';
  }
}

/// @nodoc
abstract mixin class _$HttpRequestMetricCopyWith<$Res>
    implements $HttpRequestMetricCopyWith<$Res> {
  factory _$HttpRequestMetricCopyWith(
    _HttpRequestMetric value,
    $Res Function(_HttpRequestMetric) _then,
  ) = __$HttpRequestMetricCopyWithImpl;
  @override
  @useResult
  $Res call({
    String method,
    String path,
    int count,
    int successCount,
    int failureCount,
    int cancelledCount,
    int retryCount,
    int requestBytes,
    int requestByteSamples,
    int responseBytes,
    int responseByteSamples,
    int totalDurationMicroseconds,
    int maxDurationMicroseconds,
    Map<int, int> statusCodes,
  });
}

/// @nodoc
class __$HttpRequestMetricCopyWithImpl<$Res>
    implements _$HttpRequestMetricCopyWith<$Res> {
  __$HttpRequestMetricCopyWithImpl(this._self, this._then);

  final _HttpRequestMetric _self;
  final $Res Function(_HttpRequestMetric) _then;

  /// Create a copy of HttpRequestMetric
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? method = null,
    Object? path = null,
    Object? count = null,
    Object? successCount = null,
    Object? failureCount = null,
    Object? cancelledCount = null,
    Object? retryCount = null,
    Object? requestBytes = null,
    Object? requestByteSamples = null,
    Object? responseBytes = null,
    Object? responseByteSamples = null,
    Object? totalDurationMicroseconds = null,
    Object? maxDurationMicroseconds = null,
    Object? statusCodes = null,
  }) {
    return _then(
      _HttpRequestMetric(
        method: null == method
            ? _self.method
            : method // ignore: cast_nullable_to_non_nullable
                  as String,
        path: null == path
            ? _self.path
            : path // ignore: cast_nullable_to_non_nullable
                  as String,
        count: null == count
            ? _self.count
            : count // ignore: cast_nullable_to_non_nullable
                  as int,
        successCount: null == successCount
            ? _self.successCount
            : successCount // ignore: cast_nullable_to_non_nullable
                  as int,
        failureCount: null == failureCount
            ? _self.failureCount
            : failureCount // ignore: cast_nullable_to_non_nullable
                  as int,
        cancelledCount: null == cancelledCount
            ? _self.cancelledCount
            : cancelledCount // ignore: cast_nullable_to_non_nullable
                  as int,
        retryCount: null == retryCount
            ? _self.retryCount
            : retryCount // ignore: cast_nullable_to_non_nullable
                  as int,
        requestBytes: null == requestBytes
            ? _self.requestBytes
            : requestBytes // ignore: cast_nullable_to_non_nullable
                  as int,
        requestByteSamples: null == requestByteSamples
            ? _self.requestByteSamples
            : requestByteSamples // ignore: cast_nullable_to_non_nullable
                  as int,
        responseBytes: null == responseBytes
            ? _self.responseBytes
            : responseBytes // ignore: cast_nullable_to_non_nullable
                  as int,
        responseByteSamples: null == responseByteSamples
            ? _self.responseByteSamples
            : responseByteSamples // ignore: cast_nullable_to_non_nullable
                  as int,
        totalDurationMicroseconds: null == totalDurationMicroseconds
            ? _self.totalDurationMicroseconds
            : totalDurationMicroseconds // ignore: cast_nullable_to_non_nullable
                  as int,
        maxDurationMicroseconds: null == maxDurationMicroseconds
            ? _self.maxDurationMicroseconds
            : maxDurationMicroseconds // ignore: cast_nullable_to_non_nullable
                  as int,
        statusCodes: null == statusCodes
            ? _self._statusCodes
            : statusCodes // ignore: cast_nullable_to_non_nullable
                  as Map<int, int>,
      ),
    );
  }
}
