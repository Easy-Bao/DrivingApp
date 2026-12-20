import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_credentials.freezed.dart';
part 'auth_credentials.g.dart';

@Freezed(toJson: true, toStringOverride: false)
abstract class AuthCredentials with _$AuthCredentials {
  @JsonSerializable(createToJson: true)
  const factory AuthCredentials({
    @JsonKey(readValue: _readPassengerId, fromJson: _identifier)
    required String passengerId,
    @JsonKey(readValue: _readPassengerName, fromJson: _text)
    required String passengerName,
    @JsonKey(readValue: _readPassengerEmail, fromJson: _text)
    required String passengerEmail,
    @JsonKey(readValue: _readPassengerPhone, fromJson: _text)
    required String passengerPhone,
    @JsonKey(fromJson: _text) required String token,
    @Default('') String refreshToken,
    @Default(false) bool needsVerification,
  }) = _AuthCredentials;

  const AuthCredentials._();

  factory AuthCredentials.fromJson(Map<String, dynamic> json) =>
      _$AuthCredentialsFromJson(json);

  String get accountId => passengerId;
}

Object? _readPassengerId(Map<dynamic, dynamic> json, String _) =>
    json['passengerId'] ?? json['id'];

Object? _readPassengerName(Map<dynamic, dynamic> json, String _) =>
    json['passengerName'] ?? json['name'];

Object? _readPassengerEmail(Map<dynamic, dynamic> json, String _) =>
    json['passengerEmail'] ?? json['email'];

Object? _readPassengerPhone(Map<dynamic, dynamic> json, String _) =>
    json['passengerPhone'] ?? json['phone'];

String _identifier(Object? value) => value?.toString() ?? '';

String _text(Object? value) => value as String? ?? '';
