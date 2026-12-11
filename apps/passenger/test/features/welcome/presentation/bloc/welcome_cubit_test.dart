import 'package:flutter_test/flutter_test.dart';
import 'package:passenger/src/core/session/storage_keys.dart';
import 'package:passenger/src/features/welcome/data/repositories/welcome_repository_impl.dart';
import 'package:passenger/src/features/welcome/presentation/bloc/welcome_cubit.dart';
import 'package:passenger/src/features/welcome/presentation/bloc/welcome_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<(WelcomeCubit, SharedPreferences)> _cubit(
  Map<String, Object> values,
) async {
  SharedPreferences.setMockInitialValues(values);
  final preferences = await SharedPreferences.getInstance();
  final cubit = WelcomeCubit(
    repository: WelcomeRepositoryImpl(preferences: preferences),
  );
  addTearDown(cubit.close);
  return (cubit, preferences);
}

void main() {
  test('shows the welcome once to a first-time guest', () async {
    final (cubit, preferences) = await _cubit(<String, Object>{});
    expect(cubit.state, const WelcomePending());

    await cubit.sessionResolved(isGuest: true);
    expect(cubit.state, const WelcomeVisible());
    expect(preferences.getBool(StorageKeys.welcomeSeen), isTrue);

    cubit.dismiss();
    expect(cubit.state, const WelcomeDone());
  });

  test('skips the welcome for a signed-in passenger', () async {
    final (cubit, preferences) = await _cubit(<String, Object>{});

    await cubit.sessionResolved(isGuest: false);

    expect(cubit.state, const WelcomeDone());
    expect(preferences.getBool(StorageKeys.welcomeSeen), isTrue);
  });

  test('stays done after the welcome was seen', () async {
    final (cubit, _) = await _cubit(<String, Object>{
      StorageKeys.welcomeSeen: true,
    });
    expect(cubit.state, const WelcomeDone());

    await cubit.sessionResolved(isGuest: true);

    expect(cubit.state, const WelcomeDone());
  });
}
