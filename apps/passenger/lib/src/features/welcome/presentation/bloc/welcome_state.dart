import 'package:equatable/equatable.dart';

sealed class const WelcomeState() extends Equatable {
  @override
  List<Object?> get props => [];
}

final class const WelcomePending() extends WelcomeState;

final class const WelcomeVisible() extends WelcomeState;

final class const WelcomeDone() extends WelcomeState;
