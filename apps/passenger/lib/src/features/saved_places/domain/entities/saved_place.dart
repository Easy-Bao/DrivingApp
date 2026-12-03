import 'package:equatable/equatable.dart';

class SavedPlace extends Equatable {
  const SavedPlace({
    this.id = '',
    required this.label,
    required this.iconName,
    this.savedAddress,
    this.latitude,
    this.longitude,
    this.isDefault = false,
  });

  /// Stable identity that survives renames. Empty until the place is first
  /// saved, when one is assigned.
  final String id;
  final String label;
  final String iconName;
  final String? savedAddress;
  final double? latitude;
  final double? longitude;
  final bool isDefault;

  bool get hasLocation => latitude != null && longitude != null;

  SavedPlace copyWith({
    String? id,
    String? label,
    String? iconName,
    String? savedAddress,
    double? latitude,
    double? longitude,
    bool? isDefault,
  }) {
    return SavedPlace(
      id: id ?? this.id,
      label: label ?? this.label,
      iconName: iconName ?? this.iconName,
      savedAddress: savedAddress ?? this.savedAddress,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  @override
  List<Object?> get props => [
    id,
    label,
    iconName,
    savedAddress,
    latitude,
    longitude,
    isDefault,
  ];
}
