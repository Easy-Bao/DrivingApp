import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place_defaults.dart';

part 'saved_places_state.freezed.dart';

enum SavedPlacesErrorSource { load, persistence }

@freezed
abstract class SavedPlacesState with _$SavedPlacesState {
  const factory SavedPlacesState({
    @Default(<SavedPlace>[]) List<SavedPlace> places,
    @Default(true) bool isLoading,
    String? errorMessage,
    SavedPlacesErrorSource? errorSource,
  }) = _SavedPlacesState;

  const SavedPlacesState._();

  int get defaultPlaceIndex => defaultSavedPlaceIndex(places);

  SavedPlace? get defaultPlace => defaultSavedPlace(places);
}
