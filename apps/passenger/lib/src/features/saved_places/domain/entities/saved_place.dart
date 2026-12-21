import 'package:freezed_annotation/freezed_annotation.dart';

part 'saved_place.freezed.dart';

@freezed
abstract class SavedPlace with _$SavedPlace {
  const factory SavedPlace({
    @Default('') String id,
    required String label,
    required String iconName,
    String? savedAddress,
    double? latitude,
    double? longitude,
    @Default(false) bool isDefault,
  }) = _SavedPlace;

  const SavedPlace._();

  bool get hasLocation => latitude != null && longitude != null;
}
