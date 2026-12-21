// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Profile _$ProfileFromJson(Map<String, dynamic> json) => _Profile(
  id: _readId(json, 'id') as String?,
  userId: _readUserId(json, 'userId') as String?,
  role: _readRole(json, 'role') as String?,
  name: _readName(json, 'name') as String? ?? '',
  phone: _readPhone(json, 'phone') as String? ?? '',
  email: _readEmail(json, 'email') as String? ?? '',
  address: _readAddress(json, 'address') as String? ?? '',
  gender: _readGender(json, 'gender') as String? ?? '',
  avatarPath: _readAvatarPath(json, 'avatarPath') as String? ?? '',
  avatarUrl: _readAvatarUrl(json, 'avatarUrl') as String? ?? '',
  vehicleType: _readVehicleType(json, 'vehicleType') as String? ?? '',
  plateNumber: _readPlateNumber(json, 'plateNumber') as String? ?? '',
  rating: (_readRating(json, 'rating') as num?)?.toDouble(),
  isOnline: _readIsOnline(json, 'isOnline') as bool?,
);
