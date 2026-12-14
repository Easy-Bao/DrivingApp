import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:driver/src/features/auth/domain/entities/auth_credentials.dart';
import 'package:driver/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:driver/src/features/auth/presentation/bloc/sign_in/sign_in_event.dart';
import 'package:driver/src/features/auth/presentation/validation/auth_form_validator.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';

export 'sign_in_event.dart';

part 'sign_in_state.dart';

class SignInBloc extends Bloc<SignInEvent, SignInState> {
  SignInBloc(this._authRepository) : super(const SignInInitial()) {
    on<SignInSubmitted>(_onSignInSubmitted, transformer: droppable());
  }

  final AuthRepository _authRepository;

  Future<void> _onSignInSubmitted(
    SignInSubmitted event,
    Emitter<SignInState> emit,
  ) async {
    final normalizedEmail = event.email.trim().toLowerCase();
    final password = event.password;

    final validationError =
        authFormValidator.email(normalizedEmail) ??
        authFormValidator.currentPassword(password);
    if (validationError != null) {
      emit(SignInFailure(validationError));
      return;
    }

    emit(const SignInLoading());

    final result = await _authRepository.authenticate(
      email: normalizedEmail,
      password: password,
      rememberMe: event.rememberMe,
    );

    result.fold(
      (failure) => emit(SignInFailure(ErrorHandler.getErrorMessage(failure))),
      (credentials) => emit(SignInSuccess(credentials)),
    );
  }
}
