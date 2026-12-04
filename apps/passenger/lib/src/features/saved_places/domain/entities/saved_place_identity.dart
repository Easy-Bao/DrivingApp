import 'dart:math';

import 'package:passenger/src/features/saved_places/domain/entities/saved_place.dart';

const singletonSavedPlaceLabels = {'home', 'work'};

String _normalizedLabel(String label) => label.trim().toLowerCase();

bool isSingletonSavedPlaceLabel(String label) =>
    singletonSavedPlaceLabels.contains(_normalizedLabel(label));

bool isSavedPlaceLabelTaken(Iterable<String> takenLabels, String label) {
  final wanted = _normalizedLabel(label);
  return takenLabels.any((taken) => _normalizedLabel(taken) == wanted);
}

int indexOfSavedPlaceLabel(List<SavedPlace> places, String label) {
  final wanted = _normalizedLabel(label);
  return places.indexWhere((place) => _normalizedLabel(place.label) == wanted);
}

String newSavedPlaceId([Random? random]) {
  final source = random ?? Random.secure();
  return List.generate(16, (_) => source.nextInt(16).toRadixString(16)).join();
}

({List<SavedPlace> places, bool changed}) ensureSavedPlaceIdentity(
  Iterable<SavedPlace> places, {
  String Function()? newId,
}) {
  final makeId = newId ?? newSavedPlaceId;
  final usedIds = <String>{};
  final usedLabels = <String>{};
  var changed = false;
  final result = <SavedPlace>[];
  for (final place in places) {
    var id = place.id;
    if (id.isEmpty || usedIds.contains(id)) {
      do {
        id = makeId();
      } while (usedIds.contains(id));
      changed = true;
    }
    usedIds.add(id);

    var label = place.label.trim();
    if (usedLabels.contains(_normalizedLabel(label))) {
      var suffix = 2;
      while (usedLabels.contains(_normalizedLabel('$label $suffix'))) {
        suffix++;
      }
      label = '$label $suffix';
      changed = true;
    }
    usedLabels.add(_normalizedLabel(label));

    result.add(
      id == place.id && label == place.label
          ? place
          : place.copyWith(id: id, label: label),
    );
  }
  return (places: List<SavedPlace>.unmodifiable(result), changed: changed);
}
