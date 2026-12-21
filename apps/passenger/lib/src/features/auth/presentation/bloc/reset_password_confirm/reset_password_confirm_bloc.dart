import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:passenger/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:passenger/src/features/auth/presentation/validation/auth_failure_message.dart';
import 'package:passenger/src/features/auth/presentation/validation/auth_form_validator.dart';

part 'reset_password_confirm_bloc.freezed.dart';
part 'reset_password_confirm_event.dart';
part 'reset_password_confirm_state.dart';

class ResetPasswordConfirmBloc(this._authRepository)
    extends Bloc<ResetPasswordConfirmEvent, ResetPasswordConfirmState> {
  final AuthRepository _authRepository;
  String? _verifiedCode;

  this : super(const ResetPasswordConfirmInitial()) {
    on<ResetPasswordCodeRequested>(_onCodeRequested, transformer: droppable());
    on<ResetPasswordCodeVerifyRequested>(
      _onVerifyCodeRequested,
      transformer: droppable(),
    );
    on<ResetPasswordCodeVerificationReset>((_, emit) {
      _verifiedCode = null;
      if (state is ResetPasswordCodeVerificationFailure ||
          state is ResetPasswordConfirmFailure ||
          state is ResetPasswordCodeVerified) {
        emit(const ResetPasswordConfirmInitial());
      }
    });
    on<ResetPasswordConfirmSubmitted>(
      _onResetPasswordConfirmSubmitted,
      transformer: droppable(),
    );
  }

  bool get _isBusy => switch (state) {
    ResetPasswordConfirmLoading() ||
    ResetPasswordCodeVerifying() ||
    ResetPasswordCodeResending() => true,
    _ => false,
  };

  Future<void> _onCodeRequested(
    ResetPasswordCodeRequested event,
    Emitter<ResetPasswordConfirmState> emit,
  ) async {
    if (_isBusy) return;
    _verifiedCode = null;
    emit(const ResetPasswordCodeResending());
    final result = await _authRepository.resetPassword(
      email: event.email.trim().toLowerCase(),
    );
    result.fold(
      (failure) =>
          emit(ResetPasswordConfirmFailure(safeAuthFailureMessage(failure))),
      (_) => emit(const ResetPasswordCodeSent()),
    );
  }

  Future<void> _onVerifyCodeRequested(
    ResetPasswordCodeVerifyRequested event,
    Emitter<ResetPasswordConfirmState> emit,
  ) async {
    if (_isBusy) return;
    final normalizedEmail = event.email.trim().toLowerCase();
    final emailError = authFormValidator.email(normalizedEmail);
    if (emailError != null) {
      emit(ResetPasswordCodeVerificationFailure(emailError));
      return;
    }
    final normalizedCode = event.code.trim();
    final codeError = authFormValidator.verificationCode(normalizedCode);
    if (codeError != null) {
      emit(ResetPasswordCodeVerificationFailure(codeError));
      return;
    }
    if (_verifiedCode == normalizedCode) {
      emit(const ResetPasswordCodeVerified());
      return;
    }

    emit(const ResetPasswordCodeVerifying());
    final result = await _authRepository.verifyResetOtp(
      email: normalizedEmail,
      code: normalizedCode,
    );
    result.fold(
      (failure) => emit(
        ResetPasswordCodeVerificationFailure(safeAuthFailureMessage(failure)),
      ),
      (_) {
        _verifiedCode = normalizedCode;
        emit(const ResetPasswordCodeVerified());
      },
    );
  }

  Future<void> _onResetPasswordConfirmSubmitted(
    ResetPasswordConfirmSubmitted event,
    Emitter<ResetPasswordConfirmState> emit,
  ) async {
    if (_isBusy) return;
    final newPassword = event.newPassword;
    final normalizedEmail = event.email.trim().toLowerCase();
    final normalizedCode = event.code.trim();
    final validationError =
        authFormValidator.verificationCode(normalizedCode) ??
        authFormValidator.newPassword(newPassword, personal: [normalizedEmail]);
    if (validationError != null) {
      emit(ResetPasswordConfirmFailure(validationError));
      return;
    }

    emit(const ResetPasswordConfirmLoading());

    final result = await _authRepository.confirmResetPassword(
      email: normalizedEmail,
      code: normalizedCode,
      newPassword: newPassword,
    );

    result.fold(
      (failure) =>
          emit(ResetPasswordConfirmFailure(safeAuthFailureMessage(failure))),
      (_) => emit(const ResetPasswordConfirmSuccess()),
    );
  }
}
