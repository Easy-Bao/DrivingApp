import 'package:driver/src/features/profile/domain/repositories/profile_repository.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';

class AccountCubit({required this._repository}) extends Cubit<AccountState> {
  final ProfileRepository _repository;
  int _sessionGeneration = 0;

  this : super(const AccountState());

  void reset() {
    ++_sessionGeneration;
    if (!isClosed) emit(const AccountState());
  }

  Future<void> load() async {
    if (isClosed || state.isLoading) return;
    emit(state.copyWith(isLoading: true, isSaving: false, errorMessage: null));
    final sessionGeneration = _sessionGeneration;

    try {
      final cached = await _repository.getCachedAccount();
      if (isClosed || sessionGeneration != _sessionGeneration) return;
      emit(state.copyWith(account: cached, isLoading: true));

      final result = await _repository.refreshAccount();
      if (isClosed || sessionGeneration != _sessionGeneration) return;
      result.fold(
        (failure) => emit(
          state.copyWith(
            isLoading: false,
            errorMessage: ErrorHandler.getErrorMessage(failure),
          ),
        ),
        (account) => emit(
          state.copyWith(
            account: account,
            isLoading: false,
            errorMessage: null,
          ),
        ),
      );
    } catch (error) {
      if (isClosed || sessionGeneration != _sessionGeneration) return;
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: ErrorHandler.getErrorMessage(error),
        ),
      );
    }
  }

  Future<bool> updateAccount({
    required String name,
    required String vehicleType,
    required String plateNumber,
  }) async {
    if (isClosed || state.isSaving) return false;
    emit(state.copyWith(isSaving: true, errorMessage: null));
    final sessionGeneration = _sessionGeneration;

    final result = await _repository.updateAccount(
      currentAccount: state.account,
      name: name,
      vehicleType: vehicleType,
      plateNumber: plateNumber,
    );
    if (isClosed || sessionGeneration != _sessionGeneration) return false;

    return result.fold(
      (failure) {
        emit(
          state.copyWith(
            isSaving: false,
            errorMessage: ErrorHandler.getErrorMessage(failure),
          ),
        );
        return false;
      },
      (account) {
        emit(
          state.copyWith(account: account, isSaving: false, errorMessage: null),
        );
        return true;
      },
    );
  }

  void dismissError() {
    if (isClosed || state.errorMessage == null) return;
    emit(state.copyWith(errorMessage: null));
  }
}
