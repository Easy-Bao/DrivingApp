// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'google_sign_in_outcome.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$GoogleSignUpDraft {
  String get idToken;
  String get email;
  String get name;

  /// Create a copy of GoogleSignUpDraft
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $GoogleSignUpDraftCopyWith<GoogleSignUpDraft> get copyWith =>
      _$GoogleSignUpDraftCopyWithImpl<GoogleSignUpDraft>(
        this as GoogleSignUpDraft,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as GoogleSignUpDraft;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is GoogleSignUpDraft &&
            (identical(other.idToken, _this.idToken) ||
                other.idToken == _this.idToken) &&
            (identical(other.email, _this.email) ||
                other.email == _this.email) &&
            (identical(other.name, _this.name) || other.name == _this.name));
  }

  @override
  int get hashCode {
    final _this = this as GoogleSignUpDraft;
    return Object.hash(runtimeType, _this.idToken, _this.email, _this.name);
  }
}

/// @nodoc
abstract mixin class $GoogleSignUpDraftCopyWith<$Res> {
  factory $GoogleSignUpDraftCopyWith(
    GoogleSignUpDraft value,
    $Res Function(GoogleSignUpDraft) _then,
  ) = _$GoogleSignUpDraftCopyWithImpl;
  @useResult
  $Res call({String idToken, String email, String name});
}

/// @nodoc
class _$GoogleSignUpDraftCopyWithImpl<$Res>
    implements $GoogleSignUpDraftCopyWith<$Res> {
  _$GoogleSignUpDraftCopyWithImpl(this._self, this._then);

  final GoogleSignUpDraft _self;
  final $Res Function(GoogleSignUpDraft) _then;

  /// Create a copy of GoogleSignUpDraft
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? idToken = null,
    Object? email = null,
    Object? name = null,
  }) {
    return _then(
      GoogleSignUpDraft(
        idToken: null == idToken
            ? _self.idToken
            : idToken // ignore: cast_nullable_to_non_nullable
                  as String,
        email: null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class _GoogleSignUpDraft implements GoogleSignUpDraft {
  const _GoogleSignUpDraft({
    required this.idToken,
    required this.email,
    required this.name,
  });

  @override
  final String idToken;
  @override
  final String email;
  @override
  final String name;

  /// Create a copy of GoogleSignUpDraft
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$GoogleSignUpDraftCopyWith<_GoogleSignUpDraft> get copyWith =>
      __$GoogleSignUpDraftCopyWithImpl<_GoogleSignUpDraft>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _GoogleSignUpDraft &&
            (identical(other.idToken, idToken) || other.idToken == idToken) &&
            (identical(other.email, email) || other.email == email) &&
            (identical(other.name, name) || other.name == name));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, idToken, email, name);
  }
}

/// @nodoc
abstract mixin class _$GoogleSignUpDraftCopyWith<$Res>
    implements $GoogleSignUpDraftCopyWith<$Res> {
  factory _$GoogleSignUpDraftCopyWith(
    _GoogleSignUpDraft value,
    $Res Function(_GoogleSignUpDraft) _then,
  ) = __$GoogleSignUpDraftCopyWithImpl;
  @override
  @useResult
  $Res call({String idToken, String email, String name});
}

/// @nodoc
class __$GoogleSignUpDraftCopyWithImpl<$Res>
    implements _$GoogleSignUpDraftCopyWith<$Res> {
  __$GoogleSignUpDraftCopyWithImpl(this._self, this._then);

  final _GoogleSignUpDraft _self;
  final $Res Function(_GoogleSignUpDraft) _then;

  /// Create a copy of GoogleSignUpDraft
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? idToken = null,
    Object? email = null,
    Object? name = null,
  }) {
    return _then(
      _GoogleSignUpDraft(
        idToken: null == idToken
            ? _self.idToken
            : idToken // ignore: cast_nullable_to_non_nullable
                  as String,
        email: null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
mixin _$GoogleSignInOutcome {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is GoogleSignInOutcome);
  }

  @override
  int get hashCode => runtimeType.hashCode;
}

/// @nodoc
class $GoogleSignInOutcomeCopyWith<$Res> {
  $GoogleSignInOutcomeCopyWith(
    GoogleSignInOutcome _,
    $Res Function(GoogleSignInOutcome) __,
  );
}

/// @nodoc

class GoogleSignedIn implements GoogleSignInOutcome {
  const GoogleSignedIn(this.credentials);

  final AuthCredentials credentials;

  /// Create a copy of GoogleSignInOutcome
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $GoogleSignedInCopyWith<GoogleSignedIn> get copyWith =>
      _$GoogleSignedInCopyWithImpl<GoogleSignedIn>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is GoogleSignedIn &&
            (identical(other.credentials, credentials) ||
                other.credentials == credentials));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, credentials);
  }
}

/// @nodoc
abstract mixin class $GoogleSignedInCopyWith<$Res>
    implements $GoogleSignInOutcomeCopyWith<$Res> {
  factory $GoogleSignedInCopyWith(
    GoogleSignedIn value,
    $Res Function(GoogleSignedIn) _then,
  ) = _$GoogleSignedInCopyWithImpl;
  @useResult
  $Res call({AuthCredentials credentials});

  $AuthCredentialsCopyWith<$Res> get credentials;
}

/// @nodoc
class _$GoogleSignedInCopyWithImpl<$Res>
    implements $GoogleSignedInCopyWith<$Res> {
  _$GoogleSignedInCopyWithImpl(this._self, this._then);

  final GoogleSignedIn _self;
  final $Res Function(GoogleSignedIn) _then;

  /// Create a copy of GoogleSignInOutcome
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? credentials = null}) {
    return _then(
      GoogleSignedIn(
        null == credentials
            ? _self.credentials
            : credentials // ignore: cast_nullable_to_non_nullable
                  as AuthCredentials,
      ),
    );
  }

  /// Create a copy of GoogleSignInOutcome
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $AuthCredentialsCopyWith<$Res> get credentials {
    return $AuthCredentialsCopyWith<$Res>(_self.credentials, (value) {
      return _then(_self.copyWith(credentials: value));
    });
  }
}

/// @nodoc

class GoogleProfileNeeded implements GoogleSignInOutcome {
  const GoogleProfileNeeded({required this.email, required this.name});

  final String email;
  final String name;

  /// Create a copy of GoogleSignInOutcome
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $GoogleProfileNeededCopyWith<GoogleProfileNeeded> get copyWith =>
      _$GoogleProfileNeededCopyWithImpl<GoogleProfileNeeded>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is GoogleProfileNeeded &&
            (identical(other.email, email) || other.email == email) &&
            (identical(other.name, name) || other.name == name));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, email, name);
  }
}

/// @nodoc
abstract mixin class $GoogleProfileNeededCopyWith<$Res>
    implements $GoogleSignInOutcomeCopyWith<$Res> {
  factory $GoogleProfileNeededCopyWith(
    GoogleProfileNeeded value,
    $Res Function(GoogleProfileNeeded) _then,
  ) = _$GoogleProfileNeededCopyWithImpl;
  @useResult
  $Res call({String email, String name});
}

/// @nodoc
class _$GoogleProfileNeededCopyWithImpl<$Res>
    implements $GoogleProfileNeededCopyWith<$Res> {
  _$GoogleProfileNeededCopyWithImpl(this._self, this._then);

  final GoogleProfileNeeded _self;
  final $Res Function(GoogleProfileNeeded) _then;

  /// Create a copy of GoogleSignInOutcome
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? email = null, Object? name = null}) {
    return _then(
      GoogleProfileNeeded(
        email: null == email
            ? _self.email
            : email // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}
