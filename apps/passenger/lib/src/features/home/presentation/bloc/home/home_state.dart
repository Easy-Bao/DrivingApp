import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:passenger/src/features/home/domain/entities/recent_location.dart';

part 'home_state.freezed.dart';

@freezed
abstract class HomeState with _$HomeState {
  const factory HomeState({
    @Default(false) bool isLoading,
    @Default('') String currentAddress,
    @Default('') String locationErrorMessage,
    @Default(<RecentLocation>[]) List<RecentLocation> recentLocations,
    @Default(<String>[]) List<String> nearbyPlaceNames,
  }) = _HomeState;
}
