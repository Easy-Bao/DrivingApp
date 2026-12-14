import 'dart:io';
import 'dart:typed_data';

import 'package:core_domain/core_domain.dart';
import 'package:dio/dio.dart';
import 'package:foundation/foundation.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:passenger/src/features/profile/domain/repositories/profile_repository.dart';

final class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl({
    required this.remoteDataSource,
    required this.sessionService,
  }) {
    sessionService.addSessionClearedListener(clearCachedProfile);
  }

  final ProfileRemoteDataSource remoteDataSource;
  final SessionStore sessionService;
  AvatarImage? _avatar;
  String? _avatarOwnerId;
  int _avatarVersion = 0;

  @override
  void clearCachedProfile() {
    _avatar = null;
    _avatarOwnerId = null;
  }

  @override
  Future<Profile> getCachedProfile() async {
    final passengerId = await sessionService.readPassengerId();
    if (passengerId == null || passengerId.isEmpty) return const Profile();
    return _readProfile(passengerId);
  }

  Future<Profile> _readProfile(String passengerId) async {
    final cached = await sessionService.readProfile(passengerId);
    return Profile(
      name: SafeParse.toStringValue(cached['name']),
      phone: SafeParse.toStringValue(cached['phone']),
      email: SafeParse.toStringValue(cached['email']),
      address: SafeParse.toStringValue(cached['address']),
      gender: SafeParse.toStringValue(cached['gender']),
      avatar: _avatarOwnerId == passengerId ? _avatar : null,
    );
  }

  // Returns the downloaded photo, an empty record when there is none, or null
  // when the download failed and the current photo should stay.
  Future<({AvatarImage? avatar})?> _fetchAvatar(String passengerId) async {
    try {
      final bytes = await remoteDataSource.fetchProfileAvatar(passengerId);
      return (avatar: bytes.isEmpty ? null : _newAvatar(bytes));
    } catch (_) {
      return null;
    }
  }

  AvatarImage _newAvatar(List<int> bytes) => AvatarImage(
    bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
    version: ++_avatarVersion,
  );

  @override
  Future<Result<Profile, Failure>> refreshProfile() async {
    try {
      final passengerId = await _passengerId();
      if (_avatarOwnerId != passengerId) {
        _avatar = null;
        _avatarOwnerId = passengerId;
      }
      final cached = await _readProfile(passengerId);
      final earlyAvatar = cached.avatarUrl.isEmpty
          ? null
          : _fetchAvatar(passengerId);
      final remote = Profile.fromJson(
        await remoteDataSource.fetchProfile(passengerId),
      );
      var avatar = _avatar;
      if (remote.avatarUrl.isEmpty) {
        avatar = null;
      } else {
        final fetched = await (earlyAvatar ?? _fetchAvatar(passengerId));
        if (fetched != null) avatar = fetched.avatar;
      }
      _avatar = avatar;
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
        avatarUrl: remote.avatarUrl,
        avatar: avatar,
      );
      await _cache(passengerId, profile);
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
      return const Err(ValidationFailure('Check your details and try again.'));
    }
    try {
      final passengerId = await _passengerId();
      if (_avatarOwnerId != passengerId) {
        _avatar = null;
        _avatarOwnerId = passengerId;
      }
      final cached = await _readProfile(passengerId);
      final normalizedAvatarPath = avatarPath.trim();
      var avatar = _avatar;
      if (normalizedAvatarPath.isNotEmpty) {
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
        avatar = _newAvatar(bytes);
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
      if (normalizedAvatarPath.isEmpty && remote.avatarUrl.isNotEmpty) {
        if (avatar == null) {
          final fetched = await _fetchAvatar(passengerId);
          if (fetched != null) avatar = fetched.avatar;
        }
      } else if (remote.avatarUrl.isEmpty) {
        avatar = null;
      }
      _avatar = avatar;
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
        avatarUrl: remote.avatarUrl,
        avatar: avatar,
      );
      await _cache(passengerId, profile);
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

  Future<void> _cache(String passengerId, Profile profile) async {
    if (await sessionService.readPassengerId() != passengerId) return;
    await sessionService.saveProfile(passengerId, {
      'name': profile.name,
      'phone': profile.phone,
      'email': profile.email,
      'address': profile.address,
      'gender': profile.gender,
    });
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
      return const ValidationFailure('Check your details and try again.');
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
      return const ValidationFailure('Check your details and try again.');
    }
    return ServerFailure.withStatusCode(
      'Your profile is temporarily unavailable.',
      error.statusCode,
    );
  }
  return const ServerFailure('Your profile is temporarily unavailable.');
}
