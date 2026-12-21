import 'package:core_domain/src/internal/json_parsing.dart';
import 'package:core_domain/src/profile/avatar_image.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'profile.freezed.dart';
part 'profile.g.dart';

@freezed
abstract class Profile with _$Profile {
  const factory Profile({
    @JsonKey(readValue: _readId) String? id,
    @JsonKey(readValue: _readUserId) String? userId,
    @JsonKey(readValue: _readRole) String? role,
    @Default('') @JsonKey(readValue: _readName) String name,
    @Default('') @JsonKey(readValue: _readPhone) String phone,
    @Default('') @JsonKey(readValue: _readEmail) String email,
    @Default('') @JsonKey(readValue: _readAddress) String address,
    @Default('') @JsonKey(readValue: _readGender) String gender,
    @Default('') @JsonKey(readValue: _readAvatarPath) String avatarPath,
    @Default('') @JsonKey(readValue: _readAvatarUrl) String avatarUrl,
    @JsonKey(includeFromJson: false) AvatarImage? avatar,
    @Default('') @JsonKey(readValue: _readVehicleType) String vehicleType,
    @Default('') @JsonKey(readValue: _readPlateNumber) String plateNumber,
    @JsonKey(readValue: _readRating) double? rating,
    @JsonKey(readValue: _readIsOnline) bool? isOnline,
  }) = _Profile;

  factory Profile.fromJson(Map<String, dynamic> response) =>
      _$ProfileFromJson(_payload(response));
}

Map<String, dynamic> _payload(Map<String, dynamic> response) {
  final nested = response['profile'] ?? response['user'] ?? response['data'];
  if (nested is Map) return Map<String, dynamic>.from(nested);
  return response;
}

Object? _readId(Map<dynamic, dynamic> json, String _) =>
    readFirstTrimmedNonEmpty(json, const ['id', 'profile_id', 'profileId']);

Object? _readUserId(Map<dynamic, dynamic> json, String _) =>
    readFirstTrimmedNonEmpty(json, const ['user_id', 'userId']);

Object? _readRole(Map<dynamic, dynamic> json, String _) =>
    readFirstTrimmedNonEmpty(json, const ['role']);

Object? _readName(Map<dynamic, dynamic> json, String _) =>
    readFirstTrimmedNonEmpty(json, const ['name', 'full_name', 'fullName']);

Object? _readPhone(Map<dynamic, dynamic> json, String _) =>
    readFirstTrimmedNonEmpty(json, const [
      'phone',
      'phone_number',
      'phoneNumber',
    ]);

Object? _readEmail(Map<dynamic, dynamic> json, String _) =>
    readFirstTrimmedNonEmpty(json, const [
      'email',
      'email_address',
      'emailAddress',
    ]);

Object? _readAddress(Map<dynamic, dynamic> json, String _) =>
    readFirstTrimmedNonEmpty(json, const [
      'address',
      'home_address',
      'homeAddress',
    ]);

Object? _readGender(Map<dynamic, dynamic> json, String _) =>
    readFirstTrimmedNonEmpty(json, const ['gender']);

Object? _readAvatarPath(Map<dynamic, dynamic> json, String _) =>
    readFirstTrimmedNonEmpty(json, const ['avatar_path', 'avatarPath']);

Object? _readAvatarUrl(Map<dynamic, dynamic> json, String _) =>
    readFirstTrimmedNonEmpty(json, const ['avatar_url', 'avatarUrl']);

Object? _readVehicleType(Map<dynamic, dynamic> json, String _) =>
    readFirstTrimmedNonEmpty(json, const ['vehicle_type', 'vehicleType']);

Object? _readPlateNumber(Map<dynamic, dynamic> json, String _) =>
    readFirstTrimmedNonEmpty(json, const ['plate_number', 'plateNumber']);

Object? _readRating(Map<dynamic, dynamic> json, String _) {
  for (final key in const ['rating', 'average_rating', 'averageRating']) {
    final value = readNullableDouble(json[key]);
    if (value != null) return value;
  }
  return null;
}

Object? _readIsOnline(Map<dynamic, dynamic> json, String _) {
  for (final key in const ['is_online', 'isOnline']) {
    final value = readNullableBool(json[key]);
    if (value != null) return value;
  }
  return null;
}
