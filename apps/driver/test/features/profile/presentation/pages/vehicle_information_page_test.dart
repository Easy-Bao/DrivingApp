import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/account_snapshot.dart';
import 'package:driver/src/features/profile/domain/repositories/profile_repository.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_state.dart';
import 'package:driver/src/features/profile/presentation/pages/vehicle_information_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';

class _FakeProfileRepository(this.account) implements ProfileRepository {
  AccountSnapshot account;

  @override
  Future<AccountSnapshot> getCachedAccount() async => account;

  @override
  Future<Result<AccountSnapshot, Failure>> refreshAccount() async {
    return Ok(account);
  }

  @override
  Future<Result<AccountSnapshot, Failure>> updateAccount({
    required AccountSnapshot currentAccount,
    required String name,
    required String vehicleType,
    required String plateNumber,
  }) async {
    account = AccountSnapshot(
      name: name,
      phone: currentAccount.phone,
      email: currentAccount.email,
      vehicleType: vehicleType,
      plateNumber: plateNumber,
      ratingLabel: currentAccount.ratingLabel,
      totalTrips: currentAccount.totalTrips,
      completedTrips: currentAccount.completedTrips,
      lifetimeEarnings: currentAccount.lifetimeEarnings,
      averageRating: currentAccount.averageRating,
    );
    return Ok(account);
  }
}

void main() {
  testWidgets('updates vehicle information without exposing personal fields', (
    tester,
  ) async {
    final repository = _FakeProfileRepository(
      const AccountSnapshot(
        name: 'Bao Driver',
        phone: '+639170000001',
        email: 'bao@example.com',
        vehicleType: 'Sedan',
        plateNumber: 'ABC-1234',
      ),
    );
    final cubit = AccountCubit(repository: repository)
      ..emit(AccountState(account: repository.account));
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider<AccountCubit>.value(
          value: cubit,
          child: VehicleInformationPage(onBack: () {}),
        ),
      ),
    );

    expect(find.text('Vehicle Information'), findsOneWidget);
    expect(find.text('Full Name'), findsNothing);
    expect(
      tester
          .widget<TextField>(
            find.byKey(
              const ValueKey<String>('driver-account-field-Vehicle Type'),
            ),
          )
          .readOnly,
      isFalse,
    );
    expect(
      tester
          .widget<TextField>(
            find.byKey(
              const ValueKey<String>('driver-account-field-Plate Number'),
            ),
          )
          .readOnly,
      isFalse,
    );
    expect(
      find.byKey(const ValueKey<String>('driver-account-details-save')),
      findsOneWidget,
    );
    final saveButton = tester.widget<FilledButton>(
      find.byKey(const ValueKey<String>('driver-account-details-save')),
    );
    expect(saveButton.style?.enableFeedback, isFalse);
    expect(saveButton.style?.splashFactory, NoSplash.splashFactory);

    await tester.enterText(
      find.byKey(const ValueKey<String>('driver-account-field-Vehicle Type')),
      'SUV',
    );
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey<String>('driver-account-details-save')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
    expect(cubit.state.account.vehicleType, 'SUV');
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps typed changes when the account refreshes', (tester) async {
    const saved = AccountSnapshot(
      name: 'Bao Driver',
      phone: '+639170000001',
      email: 'bao@example.com',
      vehicleType: 'Sedan',
      plateNumber: 'ABC-1234',
    );
    final cubit = AccountCubit(repository: _FakeProfileRepository(saved))
      ..emit(const AccountState(account: saved));
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider<AccountCubit>.value(
          value: cubit,
          child: VehicleInformationPage(onBack: () {}),
        ),
      ),
    );
    final vehicleField = find.byKey(
      const ValueKey<String>('driver-account-field-Vehicle Type'),
    );
    await tester.enterText(vehicleField, 'SUV');
    await tester.pump();

    cubit.emit(
      const AccountState(
        account: AccountSnapshot(
          name: 'Bao Driver',
          phone: '+639170000001',
          email: 'bao@example.com',
          vehicleType: 'Sedan',
          plateNumber: 'XYZ-9876',
        ),
      ),
    );
    await tester.pump();

    expect(tester.widget<TextField>(vehicleField).controller?.text, 'SUV');
  });
}
