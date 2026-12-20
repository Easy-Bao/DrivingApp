import 'package:freezed_annotation/freezed_annotation.dart';

part 'welcome_state.freezed.dart';

@freezed
sealed class WelcomeState with _$WelcomeState {
  const factory WelcomeState.pending() = WelcomePending;

  const factory WelcomeState.visible() = WelcomeVisible;

  const factory WelcomeState.done() = WelcomeDone;
}
