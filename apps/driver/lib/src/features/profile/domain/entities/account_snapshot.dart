import 'package:freezed_annotation/freezed_annotation.dart';

part 'account_snapshot.freezed.dart';

@freezed
abstract class AccountSnapshot with _$AccountSnapshot {
  const factory AccountSnapshot({
    @Default('') String name,
    @Default('') String phone,
    @Default('') String email,
    @Default('') String vehicleType,
    @Default('') String plateNumber,
    @Default('—') String ratingLabel,
    @Default(0) int totalTrips,
    @Default(0) int completedTrips,
    @Default(0) double lifetimeEarnings,
    @Default(0) double averageRating,
  }) = _AccountSnapshot;

  const AccountSnapshot._();

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  bool get isEmpty =>
      name.trim().isEmpty && phone.trim().isEmpty && email.trim().isEmpty;
}
