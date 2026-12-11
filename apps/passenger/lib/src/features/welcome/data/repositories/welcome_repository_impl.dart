import 'package:passenger/src/core/session/storage_keys.dart';
import 'package:passenger/src/features/welcome/domain/repositories/welcome_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class WelcomeRepositoryImpl implements WelcomeRepository {
  WelcomeRepositoryImpl({required this._preferences});

  final SharedPreferences _preferences;

  @override
  bool get hasSeenWelcome =>
      _preferences.getBool(StorageKeys.welcomeSeen) ?? false;

  @override
  Future<void> markWelcomeSeen() async {
    await _preferences.setBool(StorageKeys.welcomeSeen, true);
  }
}
