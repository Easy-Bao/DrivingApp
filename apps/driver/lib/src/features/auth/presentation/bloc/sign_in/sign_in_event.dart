import 'package:equatable/equatable.dart';

sealed class const SignInEvent() extends Equatable {
  @override
  List<Object?> get props => [];
}

final class const SignInSubmitted({
  required this.email,
  required this.password,
  this.rememberMe = false,
}) extends SignInEvent {
  final String email;
  final String password;
  final bool rememberMe;

  @override
  List<Object?> get props => [email, password, rememberMe];
}

final class const SignInWithGoogleRequested() extends SignInEvent;
