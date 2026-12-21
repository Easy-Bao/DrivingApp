import 'package:core_domain/core_domain.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'profile_state.freezed.dart';

@freezed
abstract class ProfileState with _$ProfileState {
  const factory ProfileState({
    @Default('') String name,
    @Default('') String phone,
    @Default('') String email,
    @Default('') String address,
    @Default('') String gender,
    @Default('') String avatarPath,
    @Default('') String avatarUrl,
    AvatarImage? avatar,
    @Default(false) bool isLoading,
    @Default(false) bool isSaving,
    String? errorMessage,
    String? saveErrorMessage,
  }) = _ProfileState;

  const ProfileState._();

  bool get isInitialLoading =>
      isLoading && name.isEmpty && phone.isEmpty && email.isEmpty;
}
