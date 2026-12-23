import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/account_snapshot.dart';
import 'package:driver/src/features/profile/domain/repositories/document_repository.dart';
import 'package:driver/src/features/profile/domain/repositories/profile_repository.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_state.dart';
import 'package:driver/src/features/profile/presentation/bloc/photo/driver_photo_cubit.dart';
import 'package:driver/src/features/profile/presentation/pages/personal_details_page.dart';
import 'package:driver/src/features/profile/presentation/widgets/driver_avatar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:skeletonizer/skeletonizer.dart';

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

class _Documents extends Mock implements DocumentRepository {}

class _PhotoCubit extends DriverPhotoCubit {
  _PhotoCubit() : super(_Documents());

  void show(Uint8List bytes) => emit(bytes);
}

void main() {
  testWidgets('the photo is larger than the initials and opens in full', (
    tester,
  ) async {
    final photo = _PhotoCubit();
    final account = AccountCubit(
      repository: _FakeProfileRepository(
        const AccountSnapshot(name: 'Bao Driver'),
      ),
    )..emit(const AccountState(account: AccountSnapshot(name: 'Bao Driver')));
    addTearDown(photo.close);
    addTearDown(account.close);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<DriverPhotoCubit>.value(value: photo),
          BlocProvider<AccountCubit>.value(value: account),
        ],
        child: MaterialApp(
          theme: AppTheme.main,
          home: PersonalDetailsPage(onBack: () {}),
        ),
      ),
    );
    final avatar = find.byType(DriverAvatar);
    expect(tester.getSize(avatar), const Size.square(72));

    final viewPhoto = find.byKey(const ValueKey<String>('driver-view-photo'));
    expect(viewPhoto, findsNothing);

    photo.show(Uint8List.fromList([0]));
    await tester.pump();
    expect(tester.getSize(avatar), const Size.square(144));

    final viewer = find.byKey(const ValueKey<String>('profile-photo-viewer'));
    await tester.tap(viewPhoto);
    await tester.pumpAndSettle();
    expect(viewer, findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey<String>('profile-photo-viewer-close')),
    );
    await tester.pumpAndSettle();
    expect(viewer, findsNothing);
    expect(viewPhoto, findsOneWidget);
  });

  testWidgets(
    'shows read-only contact details and updates from account state',
    (tester) async {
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

      var wentBack = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: BlocProvider<AccountCubit>.value(
            value: cubit,
            child: PersonalDetailsPage(onBack: () => wentBack = true),
          ),
        ),
      );

      expect(find.text('Personal details'), findsOneWidget);
      expect(find.text('BD'), findsOneWidget);
      expect(find.text('Your contact details'), findsNothing);
      expect(find.text('Full name'), findsOneWidget);
      expect(find.text('Bao Driver'), findsOneWidget);
      expect(find.text('Mobile number'), findsOneWidget);
      expect(find.text('+639170000001'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('bao@example.com'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Save changes'), findsNothing);
      expect(find.text('Vehicle type'), findsNothing);
      expect(
        find.text(
          'Your personal details are verified with your account and can’t be edited here.',
        ),
        findsOneWidget,
      );
      cubit.emit(
        const AccountState(account: AccountSnapshot(name: 'Updated Driver')),
      );
      await tester.pump();
      expect(find.text('Updated Driver'), findsOneWidget);
      expect(find.text('UD'), findsOneWidget);
      expect(find.text('Not provided'), findsNWidgets(2));
      await tester.tap(find.byTooltip('Back'));
      expect(wentBack, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('uses skeleton placeholders instead of a linear loading bar', (
    tester,
  ) async {
    final repository = _FakeProfileRepository(const AccountSnapshot());
    final cubit = AccountCubit(repository: repository)
      ..emit(const AccountState(isLoading: true));
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider<AccountCubit>.value(
          value: cubit,
          child: PersonalDetailsPage(onBack: () {}),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('driver-personal-details-loading')),
      findsOneWidget,
    );

    cubit.emit(
      const AccountState(
        isLoading: true,
        account: AccountSnapshot(name: 'Bao Driver', email: 'bao@example.com'),
      ),
    );
    await tester.pump();

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(Skeletonizer), findsNothing);
    expect(find.text('Bao Driver'), findsOneWidget);
  });
}
