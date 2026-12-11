import 'package:passenger/src/features/welcome/data/repositories/welcome_repository_impl.dart';
import 'package:passenger/src/features/welcome/domain/repositories/welcome_repository.dart';
import 'package:passenger/src/features/welcome/presentation/bloc/welcome_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class WelcomeDependencies {
  WelcomeDependencies({required this._preferences});

  final SharedPreferences _preferences;

  late final WelcomeRepository repository = WelcomeRepositoryImpl(
    preferences: _preferences,
  );

  late final WelcomeCubit welcomeCubit = WelcomeCubit(repository: repository);
}
