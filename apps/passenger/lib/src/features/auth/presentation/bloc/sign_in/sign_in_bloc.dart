import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:passenger/src/features/auth/domain/entities/auth_credentials.dart';
import 'package:passenger/src/features/auth/domain/entities/google_sign_in_outcome.dart';
import 'package:passenger/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:passenger/src/features/auth/presentation/bloc/sign_in/sign_in_event.dart';
import 'package:passenger/src/features/auth/presentation/validation/auth_failure_message.dart';
import 'package:passenger/src/features/auth/presentation/validation/auth_form_validator.dart';

export 'sign_in_event.dart';

part 'sign_in_bloc.freezed.dart';
part 'sign_in_state.dart';

const _googleUnavailable = 'Google sign-in is unavailable right now.';

class SignInBloc(this._authRepository, {this._googleIdTokenSource})
    extends Bloc<SignInEvent, SignInState> {
  final AuthRepository _authRepository;
  final GoogleIdTokenSource? _googleIdTokenSource;

  this : super(const SignInInitial()) {
    on<SignInSubmitted>(_onSignInSubmitted, transformer: droppable());
    on<SignInWithGoogleRequested>(
      _onSignInWithGoogleRequested,
      transformer: droppable(),
    );
  }

  Future<void> _onSignInWithGoogleRequested(
    SignInWithGoogleRequested event,
    Emitter<SignInState> emit,
  ) async {
    if (state is SignInLoading) return;
    final source = _googleIdTokenSource;
    if (source == null) {
      emit(const SignInFailure(_googleUnavailable));
      return;
    }
    emit(const SignInLoading(viaGoogle: true));
    final String? idToken;
    try {
      idToken = await source.pickAccount();
    } on GoogleSignInUnavailableException {
      emit(const SignInFailure(_googleUnavailable));
      return;
    }
    if (idToken == null) {
      emit(const SignInInitial());
      return;
    }
    final result = await _authRepository.signInWithGoogle(idToken: idToken);
    result.fold(
      (failure) => emit(SignInFailure(safeAuthFailureMessage(failure))),
      (outcome) => emit(switch (outcome) {
        GoogleSignedIn(:final credentials) => SignInSuccess(credentials),
        GoogleProfileNeeded(:final email, :final name) =>
          SignInGoogleProfileNeeded(
            GoogleSignUpDraft(idToken: idToken!, email: email, name: name),
          ),
      }),
    );
  }

  Future<void> _onSignInSubmitted(
    SignInSubmitted event,
    Emitter<SignInState> emit,
  ) async {
    final normalizedEmail = event.email.trim().toLowerCase();
    final password = event.password;

    final validationError =
        authFormValidator.email(normalizedEmail) ??
        authFormValidator.password(password, minimumLength: 1);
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
      (failure) => emit(SignInFailure(safeAuthFailureMessage(failure))),
      (credentials) {
        if (credentials.needsVerification) {
          emit(SignInNeedsVerification(normalizedEmail));
        } else {
          emit(SignInSuccess(credentials));
        }
      },
    );
  }
}
