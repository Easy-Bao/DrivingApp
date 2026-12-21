// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'top_up_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TopUpState {
  TopUpStep get step;
  CreditPaymentDetails? get details;
  Uint8List? get qrCode;
  bool get isLoadingQrCode;
  String? get qrCodeErrorMessage;
  bool get isLoading;
  String? get loadErrorMessage;
  int get amount;
  bool get isCustomAmount;
  String? get amountErrorMessage;
  Uint8List? get proof;
  String? get proofContentType;
  bool get isSubmitting;
  String? get submitErrorMessage;
  CreditTopUp? get created;

  /// Create a copy of TopUpState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $TopUpStateCopyWith<TopUpState> get copyWith =>
      _$TopUpStateCopyWithImpl<TopUpState>(this as TopUpState, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as TopUpState;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is TopUpState &&
            (identical(other.step, _this.step) || other.step == _this.step) &&
            (identical(other.details, _this.details) ||
                other.details == _this.details) &&
            const DeepCollectionEquality().equals(other.qrCode, _this.qrCode) &&
            (identical(other.isLoadingQrCode, _this.isLoadingQrCode) ||
                other.isLoadingQrCode == _this.isLoadingQrCode) &&
            (identical(other.qrCodeErrorMessage, _this.qrCodeErrorMessage) ||
                other.qrCodeErrorMessage == _this.qrCodeErrorMessage) &&
            (identical(other.isLoading, _this.isLoading) ||
                other.isLoading == _this.isLoading) &&
            (identical(other.loadErrorMessage, _this.loadErrorMessage) ||
                other.loadErrorMessage == _this.loadErrorMessage) &&
            (identical(other.amount, _this.amount) ||
                other.amount == _this.amount) &&
            (identical(other.isCustomAmount, _this.isCustomAmount) ||
                other.isCustomAmount == _this.isCustomAmount) &&
            (identical(other.amountErrorMessage, _this.amountErrorMessage) ||
                other.amountErrorMessage == _this.amountErrorMessage) &&
            const DeepCollectionEquality().equals(other.proof, _this.proof) &&
            (identical(other.proofContentType, _this.proofContentType) ||
                other.proofContentType == _this.proofContentType) &&
            (identical(other.isSubmitting, _this.isSubmitting) ||
                other.isSubmitting == _this.isSubmitting) &&
            (identical(other.submitErrorMessage, _this.submitErrorMessage) ||
                other.submitErrorMessage == _this.submitErrorMessage) &&
            (identical(other.created, _this.created) ||
                other.created == _this.created));
  }

  @override
  int get hashCode {
    final _this = this as TopUpState;
    return Object.hash(
      runtimeType,
      _this.step,
      _this.details,
      const DeepCollectionEquality().hash(_this.qrCode),
      _this.isLoadingQrCode,
      _this.qrCodeErrorMessage,
      _this.isLoading,
      _this.loadErrorMessage,
      _this.amount,
      _this.isCustomAmount,
      _this.amountErrorMessage,
      const DeepCollectionEquality().hash(_this.proof),
      _this.proofContentType,
      _this.isSubmitting,
      _this.submitErrorMessage,
      _this.created,
    );
  }

  @override
  String toString() {
    final _this = this as TopUpState;
    return 'TopUpState(step: ${_this.step}, details: ${_this.details}, qrCode: ${_this.qrCode}, isLoadingQrCode: ${_this.isLoadingQrCode}, qrCodeErrorMessage: ${_this.qrCodeErrorMessage}, isLoading: ${_this.isLoading}, loadErrorMessage: ${_this.loadErrorMessage}, amount: ${_this.amount}, isCustomAmount: ${_this.isCustomAmount}, amountErrorMessage: ${_this.amountErrorMessage}, proof: ${_this.proof}, proofContentType: ${_this.proofContentType}, isSubmitting: ${_this.isSubmitting}, submitErrorMessage: ${_this.submitErrorMessage}, created: ${_this.created})';
  }
}

/// @nodoc
abstract mixin class $TopUpStateCopyWith<$Res> {
  factory $TopUpStateCopyWith(
    TopUpState value,
    $Res Function(TopUpState) _then,
  ) = _$TopUpStateCopyWithImpl;
  @useResult
  $Res call({
    TopUpStep step,
    CreditPaymentDetails? details,
    Uint8List? qrCode,
    bool isLoadingQrCode,
    String? qrCodeErrorMessage,
    bool isLoading,
    String? loadErrorMessage,
    int amount,
    bool isCustomAmount,
    String? amountErrorMessage,
    Uint8List? proof,
    String? proofContentType,
    bool isSubmitting,
    String? submitErrorMessage,
    CreditTopUp? created,
  });

  $CreditPaymentDetailsCopyWith<$Res>? get details;
  $CreditTopUpCopyWith<$Res>? get created;
}

/// @nodoc
class _$TopUpStateCopyWithImpl<$Res> implements $TopUpStateCopyWith<$Res> {
  _$TopUpStateCopyWithImpl(this._self, this._then);

  final TopUpState _self;
  final $Res Function(TopUpState) _then;

  /// Create a copy of TopUpState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? step = null,
    Object? details = freezed,
    Object? qrCode = freezed,
    Object? isLoadingQrCode = null,
    Object? qrCodeErrorMessage = freezed,
    Object? isLoading = null,
    Object? loadErrorMessage = freezed,
    Object? amount = null,
    Object? isCustomAmount = null,
    Object? amountErrorMessage = freezed,
    Object? proof = freezed,
    Object? proofContentType = freezed,
    Object? isSubmitting = null,
    Object? submitErrorMessage = freezed,
    Object? created = freezed,
  }) {
    return _then(
      TopUpState(
        step: null == step
            ? _self.step
            : step // ignore: cast_nullable_to_non_nullable
                  as TopUpStep,
        details: freezed == details
            ? _self.details
            : details // ignore: cast_nullable_to_non_nullable
                  as CreditPaymentDetails?,
        qrCode: freezed == qrCode
            ? _self.qrCode
            : qrCode // ignore: cast_nullable_to_non_nullable
                  as Uint8List?,
        isLoadingQrCode: null == isLoadingQrCode
            ? _self.isLoadingQrCode
            : isLoadingQrCode // ignore: cast_nullable_to_non_nullable
                  as bool,
        qrCodeErrorMessage: freezed == qrCodeErrorMessage
            ? _self.qrCodeErrorMessage
            : qrCodeErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        loadErrorMessage: freezed == loadErrorMessage
            ? _self.loadErrorMessage
            : loadErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        amount: null == amount
            ? _self.amount
            : amount // ignore: cast_nullable_to_non_nullable
                  as int,
        isCustomAmount: null == isCustomAmount
            ? _self.isCustomAmount
            : isCustomAmount // ignore: cast_nullable_to_non_nullable
                  as bool,
        amountErrorMessage: freezed == amountErrorMessage
            ? _self.amountErrorMessage
            : amountErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        proof: freezed == proof
            ? _self.proof
            : proof // ignore: cast_nullable_to_non_nullable
                  as Uint8List?,
        proofContentType: freezed == proofContentType
            ? _self.proofContentType
            : proofContentType // ignore: cast_nullable_to_non_nullable
                  as String?,
        isSubmitting: null == isSubmitting
            ? _self.isSubmitting
            : isSubmitting // ignore: cast_nullable_to_non_nullable
                  as bool,
        submitErrorMessage: freezed == submitErrorMessage
            ? _self.submitErrorMessage
            : submitErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        created: freezed == created
            ? _self.created
            : created // ignore: cast_nullable_to_non_nullable
                  as CreditTopUp?,
      ),
    );
  }

  /// Create a copy of TopUpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $CreditPaymentDetailsCopyWith<$Res>? get details {
    if (_self.details == null) {
      return null;
    }

    return $CreditPaymentDetailsCopyWith<$Res>(_self.details!, (value) {
      return _then(_self.copyWith(details: value));
    });
  }

  /// Create a copy of TopUpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $CreditTopUpCopyWith<$Res>? get created {
    if (_self.created == null) {
      return null;
    }

    return $CreditTopUpCopyWith<$Res>(_self.created!, (value) {
      return _then(_self.copyWith(created: value));
    });
  }
}

/// @nodoc

class _TopUpState extends TopUpState {
  const _TopUpState({
    this.step = TopUpStep.amount,
    this.details,
    this.qrCode,
    this.isLoadingQrCode = false,
    this.qrCodeErrorMessage,
    this.isLoading = false,
    this.loadErrorMessage,
    this.amount = 100,
    this.isCustomAmount = false,
    this.amountErrorMessage,
    this.proof,
    this.proofContentType,
    this.isSubmitting = false,
    this.submitErrorMessage,
    this.created,
  }) : super._();

  @override
  @JsonKey()
  final TopUpStep step;
  @override
  final CreditPaymentDetails? details;
  @override
  final Uint8List? qrCode;
  @override
  @JsonKey()
  final bool isLoadingQrCode;
  @override
  final String? qrCodeErrorMessage;
  @override
  @JsonKey()
  final bool isLoading;
  @override
  final String? loadErrorMessage;
  @override
  @JsonKey()
  final int amount;
  @override
  @JsonKey()
  final bool isCustomAmount;
  @override
  final String? amountErrorMessage;
  @override
  final Uint8List? proof;
  @override
  final String? proofContentType;
  @override
  @JsonKey()
  final bool isSubmitting;
  @override
  final String? submitErrorMessage;
  @override
  final CreditTopUp? created;

  /// Create a copy of TopUpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$TopUpStateCopyWith<_TopUpState> get copyWith =>
      __$TopUpStateCopyWithImpl<_TopUpState>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _TopUpState &&
            (identical(other.step, step) || other.step == step) &&
            (identical(other.details, details) || other.details == details) &&
            const DeepCollectionEquality().equals(other.qrCode, qrCode) &&
            (identical(other.isLoadingQrCode, isLoadingQrCode) ||
                other.isLoadingQrCode == isLoadingQrCode) &&
            (identical(other.qrCodeErrorMessage, qrCodeErrorMessage) ||
                other.qrCodeErrorMessage == qrCodeErrorMessage) &&
            (identical(other.isLoading, isLoading) ||
                other.isLoading == isLoading) &&
            (identical(other.loadErrorMessage, loadErrorMessage) ||
                other.loadErrorMessage == loadErrorMessage) &&
            (identical(other.amount, amount) || other.amount == amount) &&
            (identical(other.isCustomAmount, isCustomAmount) ||
                other.isCustomAmount == isCustomAmount) &&
            (identical(other.amountErrorMessage, amountErrorMessage) ||
                other.amountErrorMessage == amountErrorMessage) &&
            const DeepCollectionEquality().equals(other.proof, proof) &&
            (identical(other.proofContentType, proofContentType) ||
                other.proofContentType == proofContentType) &&
            (identical(other.isSubmitting, isSubmitting) ||
                other.isSubmitting == isSubmitting) &&
            (identical(other.submitErrorMessage, submitErrorMessage) ||
                other.submitErrorMessage == submitErrorMessage) &&
            (identical(other.created, created) || other.created == created));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      step,
      details,
      const DeepCollectionEquality().hash(qrCode),
      isLoadingQrCode,
      qrCodeErrorMessage,
      isLoading,
      loadErrorMessage,
      amount,
      isCustomAmount,
      amountErrorMessage,
      const DeepCollectionEquality().hash(proof),
      proofContentType,
      isSubmitting,
      submitErrorMessage,
      created,
    );
  }

  @override
  String toString() {
    return 'TopUpState(step: $step, details: $details, qrCode: $qrCode, isLoadingQrCode: $isLoadingQrCode, qrCodeErrorMessage: $qrCodeErrorMessage, isLoading: $isLoading, loadErrorMessage: $loadErrorMessage, amount: $amount, isCustomAmount: $isCustomAmount, amountErrorMessage: $amountErrorMessage, proof: $proof, proofContentType: $proofContentType, isSubmitting: $isSubmitting, submitErrorMessage: $submitErrorMessage, created: $created)';
  }
}

/// @nodoc
abstract mixin class _$TopUpStateCopyWith<$Res>
    implements $TopUpStateCopyWith<$Res> {
  factory _$TopUpStateCopyWith(
    _TopUpState value,
    $Res Function(_TopUpState) _then,
  ) = __$TopUpStateCopyWithImpl;
  @override
  @useResult
  $Res call({
    TopUpStep step,
    CreditPaymentDetails? details,
    Uint8List? qrCode,
    bool isLoadingQrCode,
    String? qrCodeErrorMessage,
    bool isLoading,
    String? loadErrorMessage,
    int amount,
    bool isCustomAmount,
    String? amountErrorMessage,
    Uint8List? proof,
    String? proofContentType,
    bool isSubmitting,
    String? submitErrorMessage,
    CreditTopUp? created,
  });

  @override
  $CreditPaymentDetailsCopyWith<$Res>? get details;
  @override
  $CreditTopUpCopyWith<$Res>? get created;
}

/// @nodoc
class __$TopUpStateCopyWithImpl<$Res> implements _$TopUpStateCopyWith<$Res> {
  __$TopUpStateCopyWithImpl(this._self, this._then);

  final _TopUpState _self;
  final $Res Function(_TopUpState) _then;

  /// Create a copy of TopUpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? step = null,
    Object? details = freezed,
    Object? qrCode = freezed,
    Object? isLoadingQrCode = null,
    Object? qrCodeErrorMessage = freezed,
    Object? isLoading = null,
    Object? loadErrorMessage = freezed,
    Object? amount = null,
    Object? isCustomAmount = null,
    Object? amountErrorMessage = freezed,
    Object? proof = freezed,
    Object? proofContentType = freezed,
    Object? isSubmitting = null,
    Object? submitErrorMessage = freezed,
    Object? created = freezed,
  }) {
    return _then(
      _TopUpState(
        step: null == step
            ? _self.step
            : step // ignore: cast_nullable_to_non_nullable
                  as TopUpStep,
        details: freezed == details
            ? _self.details
            : details // ignore: cast_nullable_to_non_nullable
                  as CreditPaymentDetails?,
        qrCode: freezed == qrCode
            ? _self.qrCode
            : qrCode // ignore: cast_nullable_to_non_nullable
                  as Uint8List?,
        isLoadingQrCode: null == isLoadingQrCode
            ? _self.isLoadingQrCode
            : isLoadingQrCode // ignore: cast_nullable_to_non_nullable
                  as bool,
        qrCodeErrorMessage: freezed == qrCodeErrorMessage
            ? _self.qrCodeErrorMessage
            : qrCodeErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        loadErrorMessage: freezed == loadErrorMessage
            ? _self.loadErrorMessage
            : loadErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        amount: null == amount
            ? _self.amount
            : amount // ignore: cast_nullable_to_non_nullable
                  as int,
        isCustomAmount: null == isCustomAmount
            ? _self.isCustomAmount
            : isCustomAmount // ignore: cast_nullable_to_non_nullable
                  as bool,
        amountErrorMessage: freezed == amountErrorMessage
            ? _self.amountErrorMessage
            : amountErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        proof: freezed == proof
            ? _self.proof
            : proof // ignore: cast_nullable_to_non_nullable
                  as Uint8List?,
        proofContentType: freezed == proofContentType
            ? _self.proofContentType
            : proofContentType // ignore: cast_nullable_to_non_nullable
                  as String?,
        isSubmitting: null == isSubmitting
            ? _self.isSubmitting
            : isSubmitting // ignore: cast_nullable_to_non_nullable
                  as bool,
        submitErrorMessage: freezed == submitErrorMessage
            ? _self.submitErrorMessage
            : submitErrorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        created: freezed == created
            ? _self.created
            : created // ignore: cast_nullable_to_non_nullable
                  as CreditTopUp?,
      ),
    );
  }

  /// Create a copy of TopUpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $CreditPaymentDetailsCopyWith<$Res>? get details {
    if (_self.details == null) {
      return null;
    }

    return $CreditPaymentDetailsCopyWith<$Res>(_self.details!, (value) {
      return _then(_self.copyWith(details: value));
    });
  }

  /// Create a copy of TopUpState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $CreditTopUpCopyWith<$Res>? get created {
    if (_self.created == null) {
      return null;
    }

    return $CreditTopUpCopyWith<$Res>(_self.created!, (value) {
      return _then(_self.copyWith(created: value));
    });
  }
}
