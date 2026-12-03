import 'dart:convert';
import 'dart:io';

import 'package:core_domain/core_domain.dart';
import 'package:dio/dio.dart';
import 'package:foundation/foundation.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/core/session/storage_keys.dart';
import 'package:passenger/src/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:passenger/src/features/profile/domain/repositories/profile_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl({
    required this.remoteDataSource,
    required this.sessionService,
    required this.preferences,
  }) {
    sessionService.addSessionClearedListener(clearCachedProfile);
  }

  final ProfileRemoteDataSource remoteDataSource;
  final SessionStore sessionService;
  final SharedPreferences preferences;
  String _avatarData = '';
  String? _avatarOwnerId;

  @override
  void clearCachedProfile() {
    _avatarData = '';
    _avatarOwnerId = null;
  }

  @override
  Profile getCachedProfile() {
    return Profile(
      name: preferences.getString(StorageKeys.passengerName) ?? '',
      phone: preferences.getString(StorageKeys.passengerPhone) ?? '',
      email: preferences.getString(StorageKeys.passengerEmail) ?? '',
      address: preferences.getString(StorageKeys.passengerAddress) ?? '',
      gender: preferences.getString(StorageKeys.passengerGender) ?? '',
      avatarPath: preferences.getString(StorageKeys.passengerAvatarPath) ?? '',
      avatarData: _avatarData,
    );
  }

  /// The encoded photo, an empty string when there is none, or null when it
  /// could not be loaded. A profile stays usable without its photo.
  Future<String?> _fetchAvatarData(String passengerId) async {
    try {
      final bytes = await remoteDataSource.fetchProfileAvatar(passengerId);
      return bytes.isEmpty ? '' : base64Encode(bytes);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Result<Profile, Failure>> refreshProfile() async {
    try {
      final passengerId = await _passengerId();
      if (_avatarOwnerId != passengerId) {
        _avatarData = '';
        _avatarOwnerId = passengerId;
      }
      final cached = getCachedProfile();
      // When the last known profile had a photo, ask for it alongside the
      // profile instead of after it.
      final earlyAvatar = cached.avatarUrl.isEmpty
          ? null
          : _fetchAvatarData(passengerId);
      final remote = Profile.fromJson(
        await remoteDataSource.fetchProfile(passengerId),
      );
      var avatarData = _avatarData;
      if (remote.avatarUrl.isEmpty) {
        avatarData = '';
      } else {
        avatarData =
            await (earlyAvatar ?? _fetchAvatarData(passengerId)) ?? avatarData;
      }
      _avatarData = avatarData;
      _avatarOwnerId = passengerId;
      final remoteName = remote.name.trim();
      final cachedName = cached.name.trim();
      final resolvedName = remoteName.isNotEmpty && !remoteName.contains('@')
          ? remoteName
          : (cachedName.isNotEmpty && !cachedName.contains('@')
                ? cachedName
                : (remoteName.isNotEmpty ? remoteName : cachedName));
      final profile = Profile(
        id: remote.id,
        userId: remote.userId,
        role: remote.role,
        name: resolvedName,
        phone: remote.phone.isEmpty ? cached.phone : remote.phone,
        email: remote.email.isEmpty ? cached.email : remote.email,
        address: remote.address.isEmpty ? cached.address : remote.address,
        gender: remote.gender.isEmpty ? cached.gender : remote.gender,
        avatarPath: cached.avatarPath,
        avatarUrl: remote.avatarUrl,
        avatarData: avatarData,
      );
      await _cache(profile);
      return Ok(profile);
    } catch (error) {
      return Err(_mapFailure(error));
    }
  }

  @override
  Future<Result<Profile, Failure>> updateProfile({
    required String name,
    required String address,
    required String gender,
    required String avatarPath,
  }) async {
    final normalizedName = name.trim();
    if (normalizedName.isEmpty) {
      return const Err(ValidationFailure('Profile values are invalid.'));
    }
    try {
      final passengerId = await _passengerId();
      if (_avatarOwnerId != passengerId) {
        _avatarData = '';
        _avatarOwnerId = passengerId;
      }
      final cached = getCachedProfile();
      final normalizedAvatarPath = avatarPath.trim();
      var avatarData = _avatarData;
      if (normalizedAvatarPath.isNotEmpty &&
          normalizedAvatarPath != cached.avatarPath) {
        final bytes = await File(normalizedAvatarPath).readAsBytes();
        if (bytes.isEmpty || bytes.length > ProfileRepository.maxAvatarBytes) {
          return const Err(
            ValidationFailure('Choose a profile photo under 2 MB.'),
          );
        }
        await remoteDataSource.uploadProfileAvatar(
          passengerId: passengerId,
          bytes: bytes,
          fileName: _avatarFileName(normalizedAvatarPath),
        );
        avatarData = base64Encode(bytes);
      }
      final response = await remoteDataSource.updateProfile(
        passengerId: passengerId,
        data: {
          'name': normalizedName,
          'address': address.trim(),
          'gender': gender.trim(),
        },
      );
      final remote = Profile.fromJson(response);
      if (normalizedAvatarPath == cached.avatarPath &&
          remote.avatarUrl.isNotEmpty) {
        // The photo did not change, so a loaded copy is still current.
        if (avatarData.isEmpty) {
          avatarData = await _fetchAvatarData(passengerId) ?? avatarData;
        }
      } else if (remote.avatarUrl.isEmpty) {
        avatarData = '';
      }
      _avatarData = avatarData;
      _avatarOwnerId = passengerId;
      final profile = Profile(
        id: remote.id,
        userId: remote.userId,
        role: remote.role,
        name: remote.name.isEmpty ? normalizedName : remote.name,
        phone: remote.phone.isEmpty ? cached.phone : remote.phone,
        email: remote.email.isEmpty ? cached.email : remote.email,
        address: remote.address.isEmpty ? address.trim() : remote.address,
        gender: remote.gender.isEmpty ? gender.trim() : remote.gender,
        avatarPath: normalizedAvatarPath,
        avatarUrl: remote.avatarUrl,
        avatarData: avatarData,
      );
      await _cache(profile);
      return Ok(profile);
    } catch (error) {
      return Err(_mapFailure(error));
    }
  }

  Future<String> _passengerId() async {
    final passengerId = await sessionService.readPassengerId() ?? '';
    if (passengerId.isEmpty) {
      throw const CacheException(message: 'Passenger ID is not registered.');
    }
    return passengerId;
  }

  Future<void> _cache(Profile profile) async {
    await Future.wait<void>([
      preferences.setString(StorageKeys.passengerName, profile.name),
      preferences.setString(StorageKeys.passengerPhone, profile.phone),
      preferences.setString(StorageKeys.passengerEmail, profile.email),
      preferences.setString(StorageKeys.passengerAddress, profile.address),
      preferences.setString(StorageKeys.passengerGender, profile.gender),
      preferences.setString(
        StorageKeys.passengerAvatarPath,
        profile.avatarPath,
      ),
    ]);
  }

  String _avatarFileName(String path) {
    final fileName = path.split(RegExp(r'[/\\]')).last.trim();
    return fileName.isEmpty ? 'profile.jpg' : fileName;
  }
}

Failure _mapFailure(Object error) {
  if (error is DioException) {
    final statusCode = error.response?.statusCode;
    if (statusCode == 401) {
      return const AuthFailure(
        'Your passenger session has ended. Sign in again.',
      );
    }
    if (statusCode == 403) {
      return const ServerFailure.withStatusCode(
        'You do not have permission to view or update your profile.',
        403,
      );
    }
    if (statusCode == 413) {
      return const ValidationFailure('Choose a profile photo under 2 MB.');
    }
    if (statusCode == 400 || statusCode == 422) {
      return const ValidationFailure('Profile values are invalid.');
    }
    if (statusCode == null) {
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return const ServerFailure.withStatusCode(
          'Profile request timed out.',
          504,
        );
      }
      return const NetworkFailure(
        'Unable to refresh your profile. Check your connection.',
      );
    }
    return ServerFailure.withStatusCode(
      'Your profile is temporarily unavailable.',
      statusCode,
    );
  }
  if (error is CacheException) {
    return const CacheFailure('Saved profile unavailable. Try again.');
  }
  if (error is ServerException) {
    if (error.statusCode == 401) {
      return const AuthFailure(
        'Your passenger session has ended. Sign in again.',
      );
    }
    if (error.statusCode == 403) {
      return const ServerFailure.withStatusCode(
        'You do not have permission to view or update your profile.',
        403,
      );
    }
    if (error.statusCode == 400 || error.statusCode == 422) {
      return const ValidationFailure('Profile values are invalid.');
    }
    return ServerFailure.withStatusCode(
      'Your profile is temporarily unavailable.',
      error.statusCode,
    );
  }
  return const ServerFailure('Your profile is temporarily unavailable.');
}
