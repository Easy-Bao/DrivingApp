import 'dart:convert';

import 'package:foundation/foundation.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/core/session/storage_keys.dart';
import 'package:passenger/src/features/saved_places/data/dto/saved_place_dto.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place.dart';
import 'package:passenger/src/features/saved_places/domain/repositories/saved_places_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class SavedPlacesRepositoryImpl implements SavedPlacesRepository {
  SavedPlacesRepositoryImpl({
    required this._preferences,
    required this._sessionService,
  });

  final SharedPreferences _preferences;
  final SessionStore _sessionService;

  Future<String?> _currentPassengerId() async {
    final passengerId = (await _sessionService.readPassengerId())?.trim() ?? '';
    if (passengerId.isEmpty) return null;
    return passengerId;
  }

  @override
  Future<List<SavedPlace>> loadPlaces() async {
    final passengerId = await _currentPassengerId();
    if (passengerId == null) return const [];
    try {
      final key = StorageKeys.savedPlacesFor(passengerId);
      final legacy = _preferences.getString(key);
      final raw = await _sessionService.readSavedPlaces(passengerId) ?? legacy;
      await _preferences.remove(StorageKeys.savedPlaces);
      if (raw == null || raw.trim().isEmpty) {
        return const [];
      }

      final Object? decoded;
      try {
        decoded = jsonDecode(raw);
      } on FormatException {
        await _writeRaw(passengerId, const []);
        return const [];
      }
      if (decoded is! List<dynamic>) {
        await _writeRaw(passengerId, const []);
        return const [];
      }

      final places = <SavedPlace>[];
      var droppedMalformedItem = false;
      for (final item in decoded) {
        if (item is! Map) {
          droppedMalformedItem = true;
          continue;
        }
        try {
          places.add(SavedPlaceDto.fromJson(Map<String, dynamic>.from(item)));
        } catch (_) {
          droppedMalformedItem = true;
        }
      }

      if (legacy != null || droppedMalformedItem) {
        await _writeRaw(passengerId, places);
      }
      return places;
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> savePlaces(List<SavedPlace> places) async {
    final passengerId = await _currentPassengerId();
    if (passengerId == null) return;
    try {
      await _writeRaw(passengerId, places);
    } catch (_) {
      throw const CacheFailure('Failed to write saved places to storage.');
    }
  }

  Future<void> _writeRaw(String passengerId, List<SavedPlace> places) async {
    final models = places
        .map(
          (p) => SavedPlaceDto(
            id: p.id,
            label: p.label,
            iconName: p.iconName,
            savedAddress: p.savedAddress,
            latitude: p.latitude,
            longitude: p.longitude,
            isDefault: p.isDefault,
          ),
        )
        .toList();
    if (await _currentPassengerId() != passengerId) return;
    await _sessionService.saveSavedPlaces(
      passengerId,
      SavedPlaceDto.encodeList(models),
    );
    await _preferences.remove(StorageKeys.savedPlacesFor(passengerId));
  }
}
