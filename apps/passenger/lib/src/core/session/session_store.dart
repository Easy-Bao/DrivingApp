import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:foundation/foundation.dart';
import 'package:passenger/src/core/session/storage_keys.dart';

typedef PendingBidSessionCreation = ({
  String idempotencyKey,
  String requestPayload,
  bool cancelRequested,
  String? sessionId,
});

class SessionStore({FlutterSecureStorage? storage})
    implements SessionTokenStore {
  static const _defaultStorage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );
  static const _sessionKeys = [
    StorageKeys.accessToken,
    StorageKeys.refreshToken,
    StorageKeys.driverId,
    StorageKeys.passengerId,
    StorageKeys.activeRideId,
    StorageKeys.activeBidSessionId,
    StorageKeys.pendingBidSessionCreation,
    StorageKeys.pendingBidSessionCancellationId,
  ];

  final FlutterSecureStorage _storage;
  final Map<String, String> _temporaryValues = {};
  final List<void Function()> _sessionClearedListeners = [];
  bool _persistent = true;
  FutureOr<void> Function()? onActiveRideCleared;

  this : _storage = storage ?? _defaultStorage;

  bool get isPersistent => _persistent;

  Future<void> configurePersistence({required bool rememberMe}) async {
    if (!rememberMe) {
      await _deleteSessionKeys();
    }
    _temporaryValues.clear();
    _persistent = rememberMe;
  }

  Future<void> _writeValue({required String key, required String value}) async {
    if (_persistent) {
      await _storage.write(key: key, value: value);
    } else {
      _temporaryValues[key] = value;
    }
  }

  Future<String?> _readValue({required String key}) async {
    if (_persistent) return _storage.read(key: key);
    return _temporaryValues[key];
  }

  @override
  Future<void> saveToken(String token) async {
    await _writeValue(key: StorageKeys.accessToken, value: token);
  }

  @override
  Future<String?> readToken() async {
    return _readValue(key: StorageKeys.accessToken);
  }

  @override
  Future<void> saveRefreshToken(String token) async {
    await _writeValue(key: StorageKeys.refreshToken, value: token);
  }

  @override
  Future<String?> readRefreshToken() async {
    return _readValue(key: StorageKeys.refreshToken);
  }

  Future<void> savePassengerId(String passengerId) async {
    await _writeValue(key: StorageKeys.passengerId, value: passengerId);
  }

  Future<String?> readPassengerId() async {
    return _readValue(key: StorageKeys.passengerId);
  }

  Future<Map<String, dynamic>> readProfile(String passengerId) async {
    final raw = await _readValue(
      key: '${StorageKeys.profilePrefix}$passengerId',
    );
    if (raw == null) return {};
    try {
      final value = jsonDecode(raw);
      return value is Map<String, dynamic> ? value : {};
    } on FormatException {
      return {};
    }
  }

  Future<void> saveProfile(String passengerId, Map<String, String> profile) =>
      _writeValue(
        key: '${StorageKeys.profilePrefix}$passengerId',
        value: jsonEncode(profile),
      );

  Future<String?> readSavedPlaces(String passengerId) =>
      _readValue(key: StorageKeys.savedPlacesFor(passengerId));

  Future<void> saveSavedPlaces(String passengerId, String value) =>
      _writeValue(key: StorageKeys.savedPlacesFor(passengerId), value: value);

  Future<void> saveActiveRideId(String rideId) async {
    if (rideId.trim().isEmpty) return clearActiveRideId();
    await _writeValue(key: StorageKeys.activeRideId, value: rideId);
  }

  Future<String?> readActiveRideId() async {
    return _readValue(key: StorageKeys.activeRideId);
  }

  Future<void> clearActiveRideId() async {
    await _deleteKeys(const [StorageKeys.activeRideId]);
    await onActiveRideCleared?.call();
  }

  Future<void> saveActiveBidSessionId(String sessionId) async {
    await _writeValue(key: StorageKeys.activeBidSessionId, value: sessionId);
  }

  Future<String?> readActiveBidSessionId() async {
    return _readValue(key: StorageKeys.activeBidSessionId);
  }

  Future<void> deleteActiveBidSessionId() async {
    await _deleteKeys(const [StorageKeys.activeBidSessionId]);
  }

  Future<void> savePendingBidSessionCreation({
    required String idempotencyKey,
    required String requestPayload,
    bool cancelRequested = false,
    String? sessionId,
  }) async {
    final payload = <String, Object?>{
      'idempotency_key': idempotencyKey,
      'request_payload': requestPayload,
      'cancel_requested': cancelRequested,
    };
    if (_nonEmpty(sessionId) case final String id) payload['session_id'] = id;
    await _writeValue(
      key: StorageKeys.pendingBidSessionCreation,
      value: jsonEncode(payload),
    );
  }

  Future<PendingBidSessionCreation?> readPendingBidSessionCreation() async {
    final stored = _nonEmpty(
      await _readValue(key: StorageKeys.pendingBidSessionCreation),
    );
    if (stored == null) return null;

    final decoded = jsonDecode(stored);
    if (decoded is! Map) {
      throw const FormatException('Saved booking request is invalid.');
    }
    final idempotencyKey = decoded['idempotency_key'];
    final requestPayload = decoded['request_payload'];
    if (idempotencyKey is! String ||
        _nonEmpty(idempotencyKey) == null ||
        requestPayload is! String ||
        _nonEmpty(requestPayload) == null) {
      throw const FormatException('Saved booking request is incomplete.');
    }
    final sessionId = switch (decoded['session_id']) {
      null => null,
      final String id => _nonEmpty(id),
      _ => throw const FormatException('Saved booking request is incomplete.'),
    };
    return (
      idempotencyKey: idempotencyKey,
      requestPayload: requestPayload,
      cancelRequested: decoded['cancel_requested'] == true,
      sessionId: sessionId,
    );
  }

  Future<void> requestPendingBidSessionCancellation() async {
    final pending = await readPendingBidSessionCreation();
    if (pending == null || pending.cancelRequested) return;
    await _savePending(pending, cancelRequested: true);
  }

  Future<void> attachPendingBidSessionId(String sessionId) async {
    final pending = await readPendingBidSessionCreation();
    if (pending == null) return;
    await _savePending(pending, sessionId: sessionId);
  }

  Future<void> _savePending(
    PendingBidSessionCreation pending, {
    bool? cancelRequested,
    String? sessionId,
  }) => savePendingBidSessionCreation(
    idempotencyKey: pending.idempotencyKey,
    requestPayload: pending.requestPayload,
    cancelRequested: cancelRequested ?? pending.cancelRequested,
    sessionId: sessionId ?? pending.sessionId,
  );

  Future<void> deletePendingBidSessionCreation() async {
    await _deleteKeys(const [StorageKeys.pendingBidSessionCreation]);
  }

  Future<void> savePendingBidSessionCancellationId(String sessionId) async {
    final normalizedSessionId = _nonEmpty(sessionId);
    if (normalizedSessionId == null) return;
    await _writeValue(
      key: StorageKeys.pendingBidSessionCancellationId,
      value: normalizedSessionId,
    );
  }

  Future<String?> readPendingBidSessionCancellationId() async => _nonEmpty(
    await _readValue(key: StorageKeys.pendingBidSessionCancellationId),
  );

  Future<void> deletePendingBidSessionCancellationId() async {
    await _deleteKeys(const [StorageKeys.pendingBidSessionCancellationId]);
  }

  Future<void> saveChatReadAt(String rideId, DateTime readAt) async {
    final normalizedRideId = _nonEmpty(rideId);
    if (normalizedRideId == null) return;
    await _writeValue(
      key: StorageKeys.chatReadAt(normalizedRideId),
      value: readAt.toUtc().toIso8601String(),
    );
  }

  Future<DateTime?> readChatReadAt(String rideId) async {
    final normalizedRideId = _nonEmpty(rideId);
    if (normalizedRideId == null) return null;
    final rawValue = _nonEmpty(
      await _readValue(key: StorageKeys.chatReadAt(normalizedRideId)),
    );
    return rawValue == null ? null : DateTime.tryParse(rawValue)?.toUtc();
  }

  void addSessionClearedListener(void Function() listener) {
    if (!_sessionClearedListeners.contains(listener)) {
      _sessionClearedListeners.add(listener);
    }
  }

  void removeSessionClearedListener(void Function() listener) {
    _sessionClearedListeners.remove(listener);
  }

  Future<void> clearAll() async {
    await _deleteSessionKeys();
    _temporaryValues.clear();
    _persistent = true;
    for (final listener in List<void Function()>.of(_sessionClearedListeners)) {
      listener();
    }
  }

  Future<void> _deleteSessionKeys() async {
    await _deleteKeys(_sessionKeys);
    final stored = await _storage.readAll();
    await _deleteKeys(
      stored.keys.where(
        (key) =>
            key.startsWith(StorageKeys.chatReadAtPrefix) ||
            key.startsWith(StorageKeys.profilePrefix) ||
            StorageKeys.isScopedSavedPlacesKey(key),
      ),
    );
  }

  @override
  Future<void> clearSession() => clearAll();

  String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _deleteKeys(Iterable<String> keys) async {
    for (final key in keys) {
      _temporaryValues.remove(key);
    }
    await Future.wait(keys.map((key) => _storage.delete(key: key)));
  }
}
