// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'credit_top_up.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CreditTopUp {
  int get id;
  String get reference;
  int get amount;
  int get priceCentavos;
  CreditTopUpStatus get status;
  DateTime get createdAt;
  String get rejectionReason;

  /// Create a copy of CreditTopUp
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $CreditTopUpCopyWith<CreditTopUp> get copyWith =>
      _$CreditTopUpCopyWithImpl<CreditTopUp>(this as CreditTopUp, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as CreditTopUp;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is CreditTopUp &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.reference, _this.reference) ||
                other.reference == _this.reference) &&
            (identical(other.amount, _this.amount) ||
                other.amount == _this.amount) &&
            (identical(other.priceCentavos, _this.priceCentavos) ||
                other.priceCentavos == _this.priceCentavos) &&
            (identical(other.status, _this.status) ||
                other.status == _this.status) &&
            (identical(other.createdAt, _this.createdAt) ||
                other.createdAt == _this.createdAt) &&
            (identical(other.rejectionReason, _this.rejectionReason) ||
                other.rejectionReason == _this.rejectionReason));
  }

  @override
  int get hashCode {
    final _this = this as CreditTopUp;
    return Object.hash(
      runtimeType,
      _this.id,
      _this.reference,
      _this.amount,
      _this.priceCentavos,
      _this.status,
      _this.createdAt,
      _this.rejectionReason,
    );
  }

  @override
  String toString() {
    final _this = this as CreditTopUp;
    return 'CreditTopUp(id: ${_this.id}, reference: ${_this.reference}, amount: ${_this.amount}, priceCentavos: ${_this.priceCentavos}, status: ${_this.status}, createdAt: ${_this.createdAt}, rejectionReason: ${_this.rejectionReason})';
  }
}

/// @nodoc
abstract mixin class $CreditTopUpCopyWith<$Res> {
  factory $CreditTopUpCopyWith(
    CreditTopUp value,
    $Res Function(CreditTopUp) _then,
  ) = _$CreditTopUpCopyWithImpl;
  @useResult
  $Res call({
    int id,
    String reference,
    int amount,
    int priceCentavos,
    CreditTopUpStatus status,
    DateTime createdAt,
    String rejectionReason,
  });
}

/// @nodoc
class _$CreditTopUpCopyWithImpl<$Res> implements $CreditTopUpCopyWith<$Res> {
  _$CreditTopUpCopyWithImpl(this._self, this._then);

  final CreditTopUp _self;
  final $Res Function(CreditTopUp) _then;

  /// Create a copy of CreditTopUp
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? reference = null,
    Object? amount = null,
    Object? priceCentavos = null,
    Object? status = null,
    Object? createdAt = null,
    Object? rejectionReason = null,
  }) {
    return _then(
      CreditTopUp(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        reference: null == reference
            ? _self.reference
            : reference // ignore: cast_nullable_to_non_nullable
                  as String,
        amount: null == amount
            ? _self.amount
            : amount // ignore: cast_nullable_to_non_nullable
                  as int,
        priceCentavos: null == priceCentavos
            ? _self.priceCentavos
            : priceCentavos // ignore: cast_nullable_to_non_nullable
                  as int,
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as CreditTopUpStatus,
        createdAt: null == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        rejectionReason: null == rejectionReason
            ? _self.rejectionReason
            : rejectionReason // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _CreditTopUp implements CreditTopUp {
  const _CreditTopUp({
    required this.id,
    required this.reference,
    required this.amount,
    required this.priceCentavos,
    required this.status,
    required this.createdAt,
    this.rejectionReason = '',
  });

  @override
  final int id;
  @override
  final String reference;
  @override
  final int amount;
  @override
  final int priceCentavos;
  @override
  final CreditTopUpStatus status;
  @override
  final DateTime createdAt;
  @override
  @JsonKey()
  final String rejectionReason;

  /// Create a copy of CreditTopUp
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$CreditTopUpCopyWith<_CreditTopUp> get copyWith =>
      __$CreditTopUpCopyWithImpl<_CreditTopUp>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _CreditTopUp &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.reference, reference) ||
                other.reference == reference) &&
            (identical(other.amount, amount) || other.amount == amount) &&
            (identical(other.priceCentavos, priceCentavos) ||
                other.priceCentavos == priceCentavos) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.rejectionReason, rejectionReason) ||
                other.rejectionReason == rejectionReason));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      id,
      reference,
      amount,
      priceCentavos,
      status,
      createdAt,
      rejectionReason,
    );
  }

  @override
  String toString() {
    return 'CreditTopUp(id: $id, reference: $reference, amount: $amount, priceCentavos: $priceCentavos, status: $status, createdAt: $createdAt, rejectionReason: $rejectionReason)';
  }
}

/// @nodoc
abstract mixin class _$CreditTopUpCopyWith<$Res>
    implements $CreditTopUpCopyWith<$Res> {
  factory _$CreditTopUpCopyWith(
    _CreditTopUp value,
    $Res Function(_CreditTopUp) _then,
  ) = __$CreditTopUpCopyWithImpl;
  @override
  @useResult
  $Res call({
    int id,
    String reference,
    int amount,
    int priceCentavos,
    CreditTopUpStatus status,
    DateTime createdAt,
    String rejectionReason,
  });
}

/// @nodoc
class __$CreditTopUpCopyWithImpl<$Res> implements _$CreditTopUpCopyWith<$Res> {
  __$CreditTopUpCopyWithImpl(this._self, this._then);

  final _CreditTopUp _self;
  final $Res Function(_CreditTopUp) _then;

  /// Create a copy of CreditTopUp
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? id = null,
    Object? reference = null,
    Object? amount = null,
    Object? priceCentavos = null,
    Object? status = null,
    Object? createdAt = null,
    Object? rejectionReason = null,
  }) {
    return _then(
      _CreditTopUp(
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        reference: null == reference
            ? _self.reference
            : reference // ignore: cast_nullable_to_non_nullable
                  as String,
        amount: null == amount
            ? _self.amount
            : amount // ignore: cast_nullable_to_non_nullable
                  as int,
        priceCentavos: null == priceCentavos
            ? _self.priceCentavos
            : priceCentavos // ignore: cast_nullable_to_non_nullable
                  as int,
        status: null == status
            ? _self.status
            : status // ignore: cast_nullable_to_non_nullable
                  as CreditTopUpStatus,
        createdAt: null == createdAt
            ? _self.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        rejectionReason: null == rejectionReason
            ? _self.rejectionReason
            : rejectionReason // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
mixin _$CreditPaymentDetails {
  String get bankName;
  String get accountName;
  String get accountNumber;
  int get creditPriceCentavos;
  int get commissionBps;

  /// Create a copy of CreditPaymentDetails
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $CreditPaymentDetailsCopyWith<CreditPaymentDetails> get copyWith =>
      _$CreditPaymentDetailsCopyWithImpl<CreditPaymentDetails>(
        this as CreditPaymentDetails,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as CreditPaymentDetails;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is CreditPaymentDetails &&
            (identical(other.bankName, _this.bankName) ||
                other.bankName == _this.bankName) &&
            (identical(other.accountName, _this.accountName) ||
                other.accountName == _this.accountName) &&
            (identical(other.accountNumber, _this.accountNumber) ||
                other.accountNumber == _this.accountNumber) &&
            (identical(other.creditPriceCentavos, _this.creditPriceCentavos) ||
                other.creditPriceCentavos == _this.creditPriceCentavos) &&
            (identical(other.commissionBps, _this.commissionBps) ||
                other.commissionBps == _this.commissionBps));
  }

  @override
  int get hashCode {
    final _this = this as CreditPaymentDetails;
    return Object.hash(
      runtimeType,
      _this.bankName,
      _this.accountName,
      _this.accountNumber,
      _this.creditPriceCentavos,
      _this.commissionBps,
    );
  }

  @override
  String toString() {
    final _this = this as CreditPaymentDetails;
    return 'CreditPaymentDetails(bankName: ${_this.bankName}, accountName: ${_this.accountName}, accountNumber: ${_this.accountNumber}, creditPriceCentavos: ${_this.creditPriceCentavos}, commissionBps: ${_this.commissionBps})';
  }
}

/// @nodoc
abstract mixin class $CreditPaymentDetailsCopyWith<$Res> {
  factory $CreditPaymentDetailsCopyWith(
    CreditPaymentDetails value,
    $Res Function(CreditPaymentDetails) _then,
  ) = _$CreditPaymentDetailsCopyWithImpl;
  @useResult
  $Res call({
    String bankName,
    String accountName,
    String accountNumber,
    int creditPriceCentavos,
    int commissionBps,
  });
}

/// @nodoc
class _$CreditPaymentDetailsCopyWithImpl<$Res>
    implements $CreditPaymentDetailsCopyWith<$Res> {
  _$CreditPaymentDetailsCopyWithImpl(this._self, this._then);

  final CreditPaymentDetails _self;
  final $Res Function(CreditPaymentDetails) _then;

  /// Create a copy of CreditPaymentDetails
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? bankName = null,
    Object? accountName = null,
    Object? accountNumber = null,
    Object? creditPriceCentavos = null,
    Object? commissionBps = null,
  }) {
    return _then(
      CreditPaymentDetails(
        bankName: null == bankName
            ? _self.bankName
            : bankName // ignore: cast_nullable_to_non_nullable
                  as String,
        accountName: null == accountName
            ? _self.accountName
            : accountName // ignore: cast_nullable_to_non_nullable
                  as String,
        accountNumber: null == accountNumber
            ? _self.accountNumber
            : accountNumber // ignore: cast_nullable_to_non_nullable
                  as String,
        creditPriceCentavos: null == creditPriceCentavos
            ? _self.creditPriceCentavos
            : creditPriceCentavos // ignore: cast_nullable_to_non_nullable
                  as int,
        commissionBps: null == commissionBps
            ? _self.commissionBps
            : commissionBps // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc

class _CreditPaymentDetails extends CreditPaymentDetails {
  const _CreditPaymentDetails({
    required this.bankName,
    required this.accountName,
    required this.accountNumber,
    required this.creditPriceCentavos,
    required this.commissionBps,
  }) : super._();

  @override
  final String bankName;
  @override
  final String accountName;
  @override
  final String accountNumber;
  @override
  final int creditPriceCentavos;
  @override
  final int commissionBps;

  /// Create a copy of CreditPaymentDetails
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$CreditPaymentDetailsCopyWith<_CreditPaymentDetails> get copyWith =>
      __$CreditPaymentDetailsCopyWithImpl<_CreditPaymentDetails>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _CreditPaymentDetails &&
            (identical(other.bankName, bankName) ||
                other.bankName == bankName) &&
            (identical(other.accountName, accountName) ||
                other.accountName == accountName) &&
            (identical(other.accountNumber, accountNumber) ||
                other.accountNumber == accountNumber) &&
            (identical(other.creditPriceCentavos, creditPriceCentavos) ||
                other.creditPriceCentavos == creditPriceCentavos) &&
            (identical(other.commissionBps, commissionBps) ||
                other.commissionBps == commissionBps));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      bankName,
      accountName,
      accountNumber,
      creditPriceCentavos,
      commissionBps,
    );
  }

  @override
  String toString() {
    return 'CreditPaymentDetails(bankName: $bankName, accountName: $accountName, accountNumber: $accountNumber, creditPriceCentavos: $creditPriceCentavos, commissionBps: $commissionBps)';
  }
}

/// @nodoc
abstract mixin class _$CreditPaymentDetailsCopyWith<$Res>
    implements $CreditPaymentDetailsCopyWith<$Res> {
  factory _$CreditPaymentDetailsCopyWith(
    _CreditPaymentDetails value,
    $Res Function(_CreditPaymentDetails) _then,
  ) = __$CreditPaymentDetailsCopyWithImpl;
  @override
  @useResult
  $Res call({
    String bankName,
    String accountName,
    String accountNumber,
    int creditPriceCentavos,
    int commissionBps,
  });
}

/// @nodoc
class __$CreditPaymentDetailsCopyWithImpl<$Res>
    implements _$CreditPaymentDetailsCopyWith<$Res> {
  __$CreditPaymentDetailsCopyWithImpl(this._self, this._then);

  final _CreditPaymentDetails _self;
  final $Res Function(_CreditPaymentDetails) _then;

  /// Create a copy of CreditPaymentDetails
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? bankName = null,
    Object? accountName = null,
    Object? accountNumber = null,
    Object? creditPriceCentavos = null,
    Object? commissionBps = null,
  }) {
    return _then(
      _CreditPaymentDetails(
        bankName: null == bankName
            ? _self.bankName
            : bankName // ignore: cast_nullable_to_non_nullable
                  as String,
        accountName: null == accountName
            ? _self.accountName
            : accountName // ignore: cast_nullable_to_non_nullable
                  as String,
        accountNumber: null == accountNumber
            ? _self.accountNumber
            : accountNumber // ignore: cast_nullable_to_non_nullable
                  as String,
        creditPriceCentavos: null == creditPriceCentavos
            ? _self.creditPriceCentavos
            : creditPriceCentavos // ignore: cast_nullable_to_non_nullable
                  as int,
        commissionBps: null == commissionBps
            ? _self.commissionBps
            : commissionBps // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}
