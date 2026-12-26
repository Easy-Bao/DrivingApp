import 'dart:async';
import 'dart:convert';

import 'package:driver/src/core/session/storage_keys.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:foundation/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionStore({FlutterSecureStorage? storage, this._preferences})
    implements SessionTokenStore {
  static const _defaultStorage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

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
    final stored = _decodeProfile(
      await _storage.read(key: StorageKeys.driverProfile),
    );
    if (stored != null && stored[StorageKeys.driverId] == driverId) {
      return stored;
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

  Future<String?> readVehicleType() async {
    final driverId = await readDriverId();
    if (driverId == null || driverId.isEmpty) return null;
    final profile = await readProfile(driverId);
    return SafeParse.toStringValue(profile[StorageKeys.vehicleType]);
  }

  Map<String, dynamic>? _decodeProfile(String? raw) {
    if (raw == null) return null;
    try {
      return switch (jsonDecode(raw)) {
        final Map<String, dynamic> profile => profile,
        _ => null,
      };
    } on FormatException {
      return null;
    }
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

  Future<void> saveRememberSession(bool remember) async {
    await _storage.write(
      key: StorageKeys.rememberSession,
      value: remember.toString(),
    );
  }

  Future<bool> readRememberSession() async {
    final value = await _storage.read(key: StorageKeys.rememberSession);
    return value?.toLowerCase() != 'false';
  }

  Future<bool> restoreSessionOnLaunch() async {
    if (!await hasValidSession()) return false;
    if (await readRememberSession()) return true;
    final activeRideId = (await readActiveRideId())?.trim() ?? '';
    if (activeRideId.isNotEmpty) return true;
    if (await readDriverOnlineStatus() == true) return true;
    await clearSession();
    return false;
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
    if (rideId.trim().isEmpty) return clearActiveRideId();
    await _storage.write(key: StorageKeys.activeRideId, value: rideId);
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
      ...StorageKeys.signedInKeys.map((key) => _storage.delete(key: key)),
      _clearLegacyProfile(),
    ]);
  }
}
