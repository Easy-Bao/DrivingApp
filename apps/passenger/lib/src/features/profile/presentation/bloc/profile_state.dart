import 'package:core_domain/core_domain.dart';
import 'package:equatable/equatable.dart';

class ProfileState extends Equatable {
  const ProfileState({
    this.name = '',
    this.phone = '',
    this.email = '',
    this.address = '',
    this.gender = '',
    this.avatarPath = '',
    this.avatarUrl = '',
    this.avatar,
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
    this.saveErrorMessage,
  });
  final String name;
  final String phone;
  final String email;
  final String address;
  final String gender;
  final String avatarPath;
  final String avatarUrl;
  final AvatarImage? avatar;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;
  final String? saveErrorMessage;

  bool get isInitialLoading =>
      isLoading && name.isEmpty && phone.isEmpty && email.isEmpty;

  ProfileState copyWith({
    String? name,
    String? phone,
    String? email,
    String? address,
    String? gender,
    String? avatarPath,
    String? avatarUrl,
    AvatarImage? avatar,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    String? saveErrorMessage,
    bool clearError = false,
    bool clearSaveError = false,
  }) {
    return ProfileState(
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      gender: gender ?? this.gender,
      avatarPath: avatarPath ?? this.avatarPath,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      avatar: avatar ?? this.avatar,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      saveErrorMessage: clearSaveError
          ? null
          : saveErrorMessage ?? this.saveErrorMessage,
    );
  }

  @override
  List<Object?> get props => [
    name,
    phone,
    email,
    address,
    gender,
    avatarPath,
    avatarUrl,
    avatar,
    isLoading,
    isSaving,
    errorMessage,
    saveErrorMessage,
  ];
}
