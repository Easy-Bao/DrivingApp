import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:passenger/src/features/home/domain/entities/recent_location.dart';

part 'home_data.freezed.dart';

@freezed
abstract class HomeData with _$HomeData {
  const factory HomeData({
    required String currentAddress,
    required List<RecentLocation> recentLocations,
  }) = _HomeData;

  factory HomeData.fromList({
    required String currentAddress,
    required List<RecentLocation> recentLocations,
  }) => HomeData(
    currentAddress: currentAddress,
    recentLocations: List.unmodifiable(recentLocations),
  );
}
