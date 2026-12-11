import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:passenger/src/features/welcome/domain/repositories/welcome_repository.dart';
import 'package:passenger/src/features/welcome/presentation/bloc/welcome_state.dart';

class WelcomeCubit extends Cubit<WelcomeState> {
  WelcomeCubit({required WelcomeRepository repository})
    : _repository = repository,
      super(
        repository.hasSeenWelcome
            ? const WelcomeDone()
            : const WelcomePending(),
      );

  final WelcomeRepository _repository;

  Future<void> sessionResolved({required bool isGuest}) async {
    if (state is! WelcomePending) return;
    emit(isGuest ? const WelcomeVisible() : const WelcomeDone());
    try {
      await _repository.markWelcomeSeen();
    } on Object {
      return;
    }
  }

  void dismiss() {
    if (state is WelcomeVisible) emit(const WelcomeDone());
  }
}
