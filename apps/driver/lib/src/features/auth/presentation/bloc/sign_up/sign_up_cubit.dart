import 'package:driver/src/features/auth/domain/entities/auth_credentials.dart';
import 'package:driver/src/features/auth/domain/entities/google_sign_in_outcome.dart';
import 'package:driver/src/features/auth/domain/entities/sign_up_result.dart';
import 'package:driver/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:driver/src/features/auth/domain/validators/phone_number_validator.dart';
import 'package:driver/src/features/auth/presentation/validation/auth_form_validator.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'sign_up_cubit.freezed.dart';

@Freezed(toStringOverride: false)
sealed class SignUpState with _$SignUpState {
  const factory SignUpState.idle() = SignUpIdle;

  const factory SignUpState.loading() = SignUpLoading;

  const factory SignUpState.success(AuthCredentials credentials) =
      SignUpSuccess;

  const factory SignUpState.needsVerification(String email) =
      SignUpNeedsVerification;

  const factory SignUpState.failure(String message) = SignUpFailure;
}

class SignUpCubit extends Cubit<SignUpState> {
  SignUpCubit(this._repository) : super(const SignUpIdle());

  final AuthRepository _repository;

  Future<void> submit({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String vehicleType,
    required String plateNumber,
  }) async {
    if (state is SignUpLoading) return;
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedPhone = phone.trim();
    final validationError =
        authFormValidator.name(name) ??
        authFormValidator.email(normalizedEmail) ??
        authFormValidator.phone(normalizedPhone) ??
        authFormValidator.newPassword(
          password,
          personal: [
            name,
            normalizedEmail,
            normalizePhMobileNumber(normalizedPhone),
          ],
        ) ??
        authFormValidator.vehicleType(vehicleType) ??
        authFormValidator.plateNumber(plateNumber);
    if (validationError != null) {
      emit(SignUpFailure(validationError));
      return;
    }
    emit(const SignUpLoading());
    final result = await _repository.register(
      name: name.trim(),
      email: normalizedEmail,
      phone: normalizePhMobileNumber(normalizedPhone),
      password: password,
      vehicleType: vehicleType.trim(),
      plateNumber: plateNumber.trim().toUpperCase(),
    );
    if (isClosed) return;
    result.fold(
      (failure) => emit(SignUpFailure(ErrorHandler.getErrorMessage(failure))),
      (result) => emit(switch (result) {
        SignUpVerificationRequired(:final email) => SignUpNeedsVerification(
          email,
        ),
        SignUpAuthenticated(:final credentials) => SignUpSuccess(credentials),
      }),
    );
  }

  Future<void> submitGoogle({
    required GoogleSignUpDraft draft,
    required String name,
    required String phone,
    required String vehicleType,
    required String plateNumber,
  }) async {
    if (state is SignUpLoading) return;
    final normalizedPhone = phone.trim();
    final validationError =
        authFormValidator.name(name) ??
        authFormValidator.phone(normalizedPhone) ??
        authFormValidator.vehicleType(vehicleType) ??
        authFormValidator.plateNumber(plateNumber);
    if (validationError != null) {
      emit(SignUpFailure(validationError));
      return;
    }
    emit(const SignUpLoading());
    final result = await _repository.signInWithGoogle(
      idToken: draft.idToken,
      name: name.trim(),
      phone: normalizePhMobileNumber(normalizedPhone),
      vehicleType: vehicleType.trim(),
      plateNumber: plateNumber.trim().toUpperCase(),
    );
    if (isClosed) return;
    result.fold(
      (failure) => emit(SignUpFailure(ErrorHandler.getErrorMessage(failure))),
      (outcome) => emit(switch (outcome) {
        GoogleSignedIn(:final credentials) => SignUpSuccess(credentials),
        GoogleProfileNeeded() => const SignUpFailure(
          'Check your details and try again.',
        ),
      }),
    );
  }
}
