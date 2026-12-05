import 'dart:async';
import 'dart:convert';

import 'package:driver/src/core/session/storage_keys.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:foundation/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionStore({FlutterSecureStorage? storage, this._preferences})
    implements SessionTokenStore {
  static const _defaultStorage = FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  final SharedPreferences? _preferences;
  FutureOr<void> Function()? onActiveRideCleared;

  this : _storage = storage ?? _defaultStorage;

  Future<void> notifyActiveRideCleared() async {
    await onActiveRideCleared?.call();
  }

  @override
  Future<void> saveToken(String token) async {
    await _storage.write(key: StorageKeys.accessToken, value: token);
  }

  @override
  Future<String?> readToken() async {
    return _storage.read(key: StorageKeys.accessToken);
  }

  @override
  Future<void> saveRefreshToken(String token) async {
    await _storage.write(key: StorageKeys.refreshToken, value: token);
  }

  @override
  Future<String?> readRefreshToken() async {
    return _storage.read(key: StorageKeys.refreshToken);
  }

  Future<void> saveDriverId(String driverId) async {
    await _storage.write(key: StorageKeys.driverId, value: driverId);
  }

  Future<String?> readDriverId() async {
    return _storage.read(key: StorageKeys.driverId);
  }

  Future<Map<String, dynamic>> readProfile(String driverId) async {
    final raw = await _storage.read(key: StorageKeys.driverProfile);
    if (raw != null) {
      try {
        final value = jsonDecode(raw);
        if (value is Map<String, dynamic> &&
            value[StorageKeys.driverId] == driverId) {
          return value;
        }
      } on FormatException {}
    }
    final preferences = _preferences;
    if (preferences == null) return {};
    if (preferences.getString(StorageKeys.driverId) != driverId) {
      await _clearLegacyProfile();
      return {};
    }
    final profile = {
      for (final key in StorageKeys.profileCacheKeys)
        if (preferences.getString(key) case final String value) key: value,
    };
    await saveProfile(driverId, profile);
    return profile;
  }

  Future<void> saveProfile(String driverId, Map<String, String> profile) async {
    if (await readDriverId() != driverId) return;
    await _storage.write(
      key: StorageKeys.driverProfile,
      value: jsonEncode({...profile, StorageKeys.driverId: driverId}),
    );
    await _clearLegacyProfile();
  }

  Future<void> _clearLegacyProfile() async {
    final preferences = _preferences;
    if (preferences == null) return;
    await Future.wait(StorageKeys.profileCacheKeys.map(preferences.remove));
  }

  Future<bool> hasValidSession() async {
    final token = await readToken();
    final driverId = await readDriverId();
    return token?.trim().isNotEmpty == true &&
        driverId?.trim().isNotEmpty == true;
  }

  Future<void> saveDriverOnlineStatus(bool isOnline) async {
    await _storage.write(
      key: StorageKeys.driverOnlineStatus,
      value: isOnline.toString(),
    );
  }

  Future<bool?> readDriverOnlineStatus() async {
    final value = await _storage.read(key: StorageKeys.driverOnlineStatus);
    return switch (value?.toLowerCase()) {
      'true' => true,
      'false' => false,
      _ => null,
    };
  }

  Future<void> saveDriverLastActive(DateTime timestamp) async {
    await _storage.write(
      key: StorageKeys.driverLastActive,
      value: timestamp.toUtc().toIso8601String(),
    );
  }

  Future<DateTime?> readDriverLastActive() async {
    final value = await _storage.read(key: StorageKeys.driverLastActive);
    if (value == null || value.trim().isEmpty) return null;
    return DateTime.tryParse(value)?.toUtc();
  }

  Future<void> clearDriverLastActive() async {
    await _storage.delete(key: StorageKeys.driverLastActive);
  }

  Future<void> saveActiveRideId(String rideId) async {
    await _storage.write(key: StorageKeys.activeRideId, value: rideId);
    if (rideId.trim().isEmpty) {
      await notifyActiveRideCleared();
    }
  }

  Future<String?> readActiveRideId() async {
    return _storage.read(key: StorageKeys.activeRideId);
  }

  Future<void> clearActiveRideId() async {
    await _storage.delete(key: StorageKeys.activeRideId);
    await notifyActiveRideCleared();
  }

  @override
  Future<void> clearSession() async {
    await Future.wait([
      ...const [
        StorageKeys.accessToken,
        StorageKeys.refreshToken,
        StorageKeys.driverId,
        StorageKeys.driverProfile,
        StorageKeys.driverOnlineStatus,
        StorageKeys.driverOnlineSince,
        StorageKeys.driverLastActive,
        StorageKeys.passengerId,
        StorageKeys.activeRideId,
      ].map((key) => _storage.delete(key: key)),
      _clearLegacyProfile(),
    ]);
  }
}
