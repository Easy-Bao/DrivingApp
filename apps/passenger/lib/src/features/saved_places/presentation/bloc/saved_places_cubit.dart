import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place_defaults.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place_identity.dart';
import 'package:passenger/src/features/saved_places/domain/repositories/saved_places_repository.dart';
import 'package:passenger/src/features/saved_places/presentation/bloc/saved_places_state.dart';

class SavedPlacesCubit extends Cubit<SavedPlacesState> {
  SavedPlacesCubit({required this.repository})
    : super(const SavedPlacesState());

  final SavedPlacesRepository repository;
  SavedPlacesRepository get _repository => repository;
  Future<void>? _loadInFlight;
  Future<void> _mutationQueue = Future<void>.value();
  int _operationVersion = 0;

  Future<void> loadPlaces() async {
    final existingLoad = _loadInFlight;
    if (existingLoad != null) {
      await existingLoad;
      return;
    }

    late final Future<void> request;
    request = _loadOnce().whenComplete(() {
      if (identical(_loadInFlight, request)) {
        _loadInFlight = null;
      }
    });
    _loadInFlight = request;
    await request;
  }

  /// Drops in-memory places when the passenger session ends so the next
  /// account never sees them.
  void clear() {
    _operationVersion++;
    _loadInFlight = null;
    if (!isClosed) emit(const SavedPlacesState(isLoading: false));
  }

  Future<void> invalidateAndReload() async {
    _operationVersion++;
    _loadInFlight = null;
    await loadPlaces();
  }

  Future<void> syncHomeAddress(String newAddress) async {
    final trimmed = newAddress.trim();
    if (trimmed.isEmpty) return;
    final homeIndex = state.places.indexWhere(
      (p) => p.label.toLowerCase() == 'home',
    );
    if (homeIndex != -1) {
      final currentHome = state.places[homeIndex];
      if (currentHome.savedAddress?.trim() == trimmed) return;
      final updated = currentHome.copyWith(savedAddress: trimmed);
      await replacePlace(homeIndex, updated);
    } else {
      await addPlace(
        SavedPlace(label: 'Home', iconName: 'house', savedAddress: trimmed),
      );
    }
  }

  Future<void> _loadOnce() async {
    if (isClosed) return;
    final version = ++_operationVersion;
    emit(state.copyWith(isLoading: true, clearErrorMessage: true));

    try {
      final loadedPlaces = await _repository.loadPlaces();
      if (isClosed || version != _operationVersion) return;
      final identified = ensureSavedPlaceIdentity(loadedPlaces);
      final places = normalizeSavedPlaceDefaults(identified.places);
      String? repairErrorMessage;
      if (identified.changed || _needsDefaultRepair(loadedPlaces)) {
        try {
          await _repository.savePlaces(places);
        } catch (error, stackTrace) {
          repairErrorMessage = ErrorHandler.getErrorMessage(error, stackTrace);
        }
      }
      if (isClosed || version != _operationVersion) return;
      emit(
        SavedPlacesState(
          places: places,
          isLoading: false,
          errorMessage: repairErrorMessage,
          errorSource: repairErrorMessage == null
              ? null
              : SavedPlacesErrorSource.load,
        ),
      );
    } catch (error) {
      if (isClosed || version != _operationVersion) return;
      emit(
        SavedPlacesState(
          places: state.places,
          isLoading: false,
          errorMessage: ErrorHandler.getErrorMessage(error),
          errorSource: SavedPlacesErrorSource.load,
        ),
      );
    }
  }

  /// Adds a place, or updates the existing one with the same name, so a
  /// name is never used twice. The existing place keeps its id and whether
  /// it is shown on Home.
  Future<void> addPlace(SavedPlace place) {
    return _enqueueMutation(() async {
      final existingIndex = indexOfSavedPlaceLabel(state.places, place.label);
      if (existingIndex == -1) {
        await _persistPlaces([...state.places, place]);
        return;
      }
      final existing = state.places[existingIndex];
      final updated = [...state.places]
        ..[existingIndex] = place.copyWith(
          id: existing.id,
          isDefault: place.isDefault || existing.isDefault,
        );
      await _persistPlaces(updated);
    });
  }

  /// Index of the place with [id], or -1.
  int indexOfId(String id) =>
      id.isEmpty ? -1 : state.places.indexWhere((place) => place.id == id);

  Future<void> removePlace(int index) {
    return _enqueueMutation(() async {
      if (index < 0 || index >= state.places.length) return;
      final updated = [...state.places]..removeAt(index);
      await _persistPlaces(updated);
    });
  }

  Future<void> restorePlace(int index, SavedPlace place) {
    return _enqueueMutation(() async {
      final base = place.isDefault
          ? [
              for (final existing in state.places)
                existing.copyWith(isDefault: false),
            ]
          : [...state.places];
      final targetIndex = index.clamp(0, base.length);
      base.insert(targetIndex, place);
      await _persistPlaces(base);
    });
  }

  void dismissError() {
    if (isClosed || state.errorMessage == null) return;
    emit(state.copyWith(clearErrorMessage: true));
  }

  Future<void> replacePlace(int index, SavedPlace place) {
    return _enqueueMutation(() async {
      if (index < 0 || index >= state.places.length) return;
      final replacement = place.copyWith(
        id: state.places[index].id,
        isDefault: place.isDefault || state.places[index].isDefault,
      );
      final updated = [...state.places]..[index] = replacement;
      await _persistPlaces(updated);
    });
  }

  Future<void> setDefaultPlace(int index) {
    return _enqueueMutation(() async {
      if (index < 0 || index >= state.places.length) return;

      final updated = [
        for (var placeIndex = 0; placeIndex < state.places.length; placeIndex++)
          state.places[placeIndex].copyWith(isDefault: placeIndex == index),
      ];
      await _persistPlaces(updated);
    });
  }

  Future<void> _enqueueMutation(Future<void> Function() action) {
    final next = _mutationQueue.then((_) => action());
    _mutationQueue = next.catchError((Object _, StackTrace _) {});
    return next;
  }

  Future<void> _persistPlaces(List<SavedPlace> places) async {
    if (isClosed) return;
    final version = ++_operationVersion;
    final previous = state;
    final normalizedPlaces = normalizeSavedPlaceDefaults(
      ensureSavedPlaceIdentity(places).places,
    );
    emit(state.copyWith(places: normalizedPlaces, clearErrorMessage: true));
    try {
      await _repository.savePlaces(normalizedPlaces);
    } catch (error, stackTrace) {
      if (isClosed || version != _operationVersion) return;
      emit(
        previous.copyWith(
          errorMessage: ErrorHandler.getErrorMessage(error, stackTrace),
          errorSource: SavedPlacesErrorSource.persistence,
        ),
      );
    }
  }

  bool _needsDefaultRepair(List<SavedPlace> places) {
    if (places.isEmpty) return false;
    return places.where((place) => place.isDefault).length != 1;
  }
}
