import 'package:freezed_annotation/freezed_annotation.dart';

part 'recent_location.freezed.dart';

@freezed
abstract class RecentLocation with _$RecentLocation {
  const factory RecentLocation({
    required String title,
    required String subtitle,
    required double latitude,
    required double longitude,
  }) = _RecentLocation;
}
