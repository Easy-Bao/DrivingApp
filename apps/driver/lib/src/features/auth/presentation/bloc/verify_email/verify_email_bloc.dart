import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:driver/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:driver/src/features/auth/presentation/validation/auth_form_validator.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'verify_email_event.dart';
part 'verify_email_bloc.freezed.dart';
part 'verify_email_state.dart';

class VerifyEmailBloc(this._repository)
    extends Bloc<VerifyEmailEvent, VerifyEmailState> {
  static const resendCooldownSeconds = 60;

  final AuthRepository _repository;
  Timer? _timer;
  int _seconds = resendCooldownSeconds;

  this : super(const VerifyEmailInitial()) {
    on<VerifyEmailTimerStarted>(_onTimerStarted);
    on<VerifyEmailTimerTicked>(_onTimerTicked);
    on<VerifyEmailSubmitted>(_onSubmitted, transformer: droppable());
    on<VerifyEmailResendRequested>(
      _onResendRequested,
      transformer: droppable(),
    );
  }

  void _onTimerStarted(
    VerifyEmailTimerStarted event,
    Emitter<VerifyEmailState> emit,
  ) {
    _timer?.cancel();
    _seconds = resendCooldownSeconds;
    emit(const VerifyEmailWaiting(resendCooldownSeconds));
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (isClosed) {
        timer.cancel();
        return;
      }
      _seconds = _seconds <= 1 ? 0 : _seconds - 1;
      if (_seconds == 0) timer.cancel();
      add(VerifyEmailTimerTicked(_seconds));
    });
  }

  void _onTimerTicked(
    VerifyEmailTimerTicked event,
    Emitter<VerifyEmailState> emit,
  ) {
    final remaining = event.secondsRemaining < 0 ? 0 : event.secondsRemaining;
    _seconds = remaining;
    switch (state) {
      case VerifyEmailVerifying():
        emit(VerifyEmailVerifying(secondsRemaining: remaining));
      case VerifyEmailFailure(:final message):
        emit(VerifyEmailFailure(message, secondsRemaining: remaining));
      case VerifyEmailSuccess() ||
          VerifyEmailResending() ||
          VerifyEmailResendFailure():
        return;
      case VerifyEmailInitial() || VerifyEmailWaiting() || VerifyEmailResent():
        emit(VerifyEmailWaiting(remaining));
    }
  }

  Future<void> _onSubmitted(
    VerifyEmailSubmitted event,
    Emitter<VerifyEmailState> emit,
  ) async {
    final code = event.code.trim();
    final codeError = authFormValidator.verificationCode(code);
    if (codeError != null) {
      emit(VerifyEmailFailure(codeError, secondsRemaining: _seconds));
      return;
    }
    emit(VerifyEmailVerifying(secondsRemaining: _seconds));
    final result = await _repository.verifyEmailCode(
      email: event.email.trim().toLowerCase(),
      code: code,
    );
    if (isClosed) return;
    switch (result) {
      case Err(:final failure):
        emit(
          VerifyEmailFailure(
            ErrorHandler.getErrorMessage(failure),
            secondsRemaining: _seconds,
          ),
        );
      case Ok():
        _timer?.cancel();
        emit(const VerifyEmailSuccess());
    }
  }

  Future<void> _onResendRequested(
    VerifyEmailResendRequested event,
    Emitter<VerifyEmailState> emit,
  ) async {
    if (_seconds > 0) return;
    emit(const VerifyEmailResending());
    final result = await _repository.requestVerificationCode(
      email: event.email.trim().toLowerCase(),
    );
    if (isClosed) return;
    switch (result) {
      case Err(:final failure):
        emit(VerifyEmailResendFailure(ErrorHandler.getErrorMessage(failure)));
      case Ok():
        emit(const VerifyEmailResent());
        add(const VerifyEmailTimerStarted());
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
