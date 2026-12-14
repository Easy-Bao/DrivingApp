import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/account_snapshot.dart';
import 'package:driver/src/features/profile/domain/repositories/profile_repository.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_cubit.dart';
import 'package:driver/src/features/profile/presentation/widgets/driver_tab_avatar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  test('initials use the first and last name', () {
    expect(const AccountSnapshot(name: ' Juan  dela Cruz ').initials, 'JC');
    expect(const AccountSnapshot(name: 'bao').initials, 'B');
    expect(const AccountSnapshot().initials, '');
  });

  testWidgets('shows the driver initials once the account loads', (
    tester,
  ) async {
    final repository = _MockProfileRepository();
    when(() => repository.getCachedAccount())
        .thenAnswer((_) async => const AccountSnapshot(name: 'Bao Driver'));
    when(() => repository.refreshAccount())
        .thenAnswer((_) async => const Err(NetworkFailure('offline')));
    final cubit = AccountCubit(repository: repository);
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Center(
          child: DriverTabAvatar(
            accountCubit: cubit,
            color: Colors.black,
            fallbackIcon: AppIcons.account,
          ),
        ),
      ),
    );

    expect(find.byType(AppIcon), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('driver-profile-tab-avatar')),
      findsNothing,
    );

    await cubit.load();
    await tester.pump();

    expect(
      find.byKey(const ValueKey<String>('driver-profile-tab-avatar')),
      findsOneWidget,
    );
    expect(find.text('BD'), findsOneWidget);
  });
}
