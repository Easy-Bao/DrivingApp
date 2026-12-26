import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:driver/src/core/vehicle/plate_scan_button.dart';
import 'package:driver/src/features/profile/domain/entities/account_snapshot.dart';
import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:driver/src/features/profile/domain/repositories/document_repository.dart';
import 'package:driver/src/features/profile/domain/repositories/profile_repository.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_state.dart';
import 'package:driver/src/features/profile/presentation/bloc/photo/vehicle_photo_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/verification/driver_verification_cubit.dart';
import 'package:driver/src/features/profile/presentation/pages/vehicle_information_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vector_graphics/vector_graphics_compat.dart';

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

const _vehicleKey = ValueKey<String>('driver-account-field-Vehicle Type');
const _saveKey = ValueKey<String>('driver-account-details-save');

Future<void> _chooseVehicle(WidgetTester tester, String type) async {
  await tester.tap(find.byKey(_vehicleKey));
  await tester.pumpAndSettle();
  await tester.tap(find.text(type).last);
  await tester.pumpAndSettle();
}

Widget _page(AccountCubit cubit) => MaterialApp(
  theme: AppTheme.main,
  home: BlocProvider<AccountCubit>.value(
    value: cubit,
    child: VehicleInformationPage(
      verification: DriverVerification.underReview,
      onBack: () {},
    ),
  ),
);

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
        plateNumber: 'ABC 123',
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
          child: VehicleInformationPage(
            verification: DriverVerification.underReview,
            onBack: () {},
          ),
        ),
      ),
    );

    expect(find.text('Vehicle information'), findsOneWidget);
    expect(find.text('Full Name'), findsNothing);
    final plateSvg = tester.widget<SvgPicture>(
      find.byWidgetPredicate(
        (widget) =>
            widget is SvgPicture &&
            widget.bytesLoader is AssetBytesLoader &&
            (widget.bytesLoader as AssetBytesLoader).assetName ==
                'assets/vehicle/plate-number-icon.svg',
      ),
    );
    expect(plateSvg.colorFilter, isNull);
    expect(plateSvg.width, 24);
    expect(plateSvg.height, 24);
    expect(plateSvg.fit, BoxFit.contain);
    expect(find.byIcon(AppIcons.plateNumber), findsNothing);
    expect(
      tester.widget<AppSelectField<String>>(find.byKey(_vehicleKey)).value,
      isNull,
    );
    expect(
      tester
          .widget<TextField>(
            find.byKey(
              const ValueKey<String>('driver-account-field-Plate number'),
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

    await _chooseVehicle(tester, 'Tricycle');
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is AppSvg &&
            widget.asset == 'vehicles/tricycle' &&
            widget.width == 24,
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(_saveKey));
    await tester.pumpAndSettle();
    expect(find.text('Change your vehicle?'), findsOneWidget);
    await tester.tap(find.text('Change vehicle'));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
    expect(cubit.state.account.vehicleType, 'Tricycle');
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps edits when the account refreshes', (tester) async {
    const saved = AccountSnapshot(
      name: 'Bao Driver',
      phone: '+639170000001',
      email: 'bao@example.com',
      vehicleType: 'Sedan',
      plateNumber: 'ABC 123',
    );
    final cubit = AccountCubit(repository: _FakeProfileRepository(saved))
      ..emit(const AccountState(account: saved));
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider<AccountCubit>.value(
          value: cubit,
          child: VehicleInformationPage(
            verification: DriverVerification.underReview,
            onBack: () {},
          ),
        ),
      ),
    );
    await _chooseVehicle(tester, 'Bao Bao');

    cubit.emit(
      const AccountState(
        account: AccountSnapshot(
          name: 'Bao Driver',
          phone: '+639170000001',
          email: 'bao@example.com',
          vehicleType: 'Sedan',
          plateNumber: 'XYZ 987',
        ),
      ),
    );
    await tester.pump();

    expect(
      tester.widget<AppSelectField<String>>(find.byKey(_vehicleKey)).value,
      'Bao Bao',
    );
  });

  testWidgets('shows a saved vehicle type written another way as chosen', (
    tester,
  ) async {
    const saved = AccountSnapshot(
      name: 'Bao Driver',
      phone: '+639170000001',
      email: 'bao@example.com',
      vehicleType: 'tricycle',
      plateNumber: 'ABC 123',
    );
    final cubit = AccountCubit(repository: _FakeProfileRepository(saved))
      ..emit(const AccountState(account: saved));
    addTearDown(cubit.close);

    await tester.pumpWidget(_page(cubit));

    expect(
      tester.widget<AppSelectField<String>>(find.byKey(_vehicleKey)).value,
      'Tricycle',
    );
    expect(find.byType(AppVehiclePicture), findsNWidgets(2));
    expect(tester.widget<FilledButton>(find.byKey(_saveKey)).onPressed, isNull);
  });

  testWidgets('a vehicle change asks first, then leads to new papers', (
    tester,
  ) async {
    const saved = AccountSnapshot(
      name: 'Bao Driver',
      phone: '+639170000001',
      email: 'bao@example.com',
      vehicleType: 'Tricycle',
      plateNumber: 'ABC 123',
    );
    final repository = _FakeProfileRepository(saved);
    final cubit = AccountCubit(repository: repository)
      ..emit(const AccountState(account: saved));
    addTearDown(cubit.close);
    var vehicleChanged = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider<AccountCubit>.value(
          value: cubit,
          child: VehicleInformationPage(
            verification: DriverVerification.underReview,
            onBack: () {},
            onVehicleChanged: () => vehicleChanged++,
          ),
        ),
      ),
    );
    await _chooseVehicle(tester, 'Bao Bao');
    await tester.tap(find.byKey(_saveKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(repository.account.vehicleType, 'Tricycle');
    expect(vehicleChanged, 0);

    await tester.tap(find.byKey(_saveKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change vehicle'));
    await tester.pumpAndSettle();

    expect(repository.account.vehicleType, 'Bao Bao');
    expect(vehicleChanged, 1);
  });

  testWidgets('a verified vehicle is shown but cannot be edited', (
    tester,
  ) async {
    const saved = AccountSnapshot(
      vehicleType: 'Tricycle',
      plateNumber: 'XYZ 987',
    );
    final cubit = AccountCubit(repository: _FakeProfileRepository(saved))
      ..emit(const AccountState(account: saved));
    addTearDown(cubit.close);
    Widget page(DriverVerification verification) => MaterialApp(
      theme: AppTheme.main,
      home: BlocProvider<AccountCubit>.value(
        value: cubit,
        child: VehicleInformationPage(
          verification: verification,
          onBack: () {},
        ),
      ),
    );
    final note = find.text(
      'Your vehicle is verified and can no longer be changed.',
    );

    for (final verification in DriverVerification.values) {
      await tester.pumpWidget(page(verification));
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is AppSvg &&
              widget.asset == 'vehicles/tricycle' &&
              widget.width == 24,
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is SvgPicture &&
              widget.bytesLoader is AssetBytesLoader &&
              (widget.bytesLoader as AssetBytesLoader).assetName ==
                  'assets/vehicle/plate-number-icon.svg',
        ),
        findsOneWidget,
      );
      final canEdit =
          verification == DriverVerification.needsDocuments ||
          verification == DriverVerification.underReview;
      expect(find.text('Tricycle'), findsOneWidget, reason: '$verification');
      expect(find.text('XYZ 987'), findsOneWidget, reason: '$verification');
      expect(
        find.byType(TextField),
        canEdit ? findsOneWidget : findsNothing,
        reason: '$verification',
      );
      expect(
        find.byKey(_saveKey),
        canEdit ? findsOneWidget : findsNothing,
        reason: '$verification',
      );
      expect(
        note,
        verification.isAccountVerified ? findsOneWidget : findsNothing,
        reason: '$verification',
      );
    }
  });

  group('vehicle photo', () {
    Future<void> pumpWith(
      WidgetTester tester,
      DriverDocumentStatus? status, {
      VoidCallback? onAddPhoto,
    }) async {
      final documents = _Documents();
      when(documents.fetchSummary).thenAnswer(
        (_) async => Ok(
          DriverDocumentSummary.fromDocuments([
            if (status != null)
              DriverDocument(
                id: 5,
                type: DriverDocumentType.vehiclePhoto,
                status: status,
                contentType: 'image/jpeg',
              ),
          ]),
        ),
      );
      when(() => documents.fetchContent(5))
          .thenAnswer((_) async => Ok(Uint8List.fromList([0])));
      final photo = VehiclePhotoCubit(documents);
      final account = AccountCubit(
        repository: _FakeProfileRepository(const AccountSnapshot()),
      );
      addTearDown(photo.close);
      addTearDown(account.close);
      await photo.load();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AccountCubit>.value(value: account),
              BlocProvider<VehiclePhotoCubit>.value(value: photo),
            ],
            child: VehicleInformationPage(
              verification: DriverVerification.verified,
              onBack: () {},
              onAddPhoto: onAddPhoto,
            ),
          ),
        ),
      );
    }

    final photo = find.byKey(const ValueKey<String>('driver-vehicle-photo'));
    final addPhoto = find.byKey(
      const ValueKey<String>('driver-vehicle-add-photo'),
    );

    testWidgets('is shown once it was sent', (tester) async {
      await pumpWith(tester, DriverDocumentStatus.approved, onAddPhoto: () {});
      expect(photo, findsOneWidget);
      expect(addPhoto, findsNothing);
    });

    testWidgets('can be added while it is missing or refused', (tester) async {
      var added = 0;
      for (final status in [null, DriverDocumentStatus.rejected]) {
        await pumpWith(tester, status, onAddPhoto: () => added++);
        expect(photo, findsNothing);
        await tester.tap(addPhoto);
      }
      expect(added, 2);
    });
  });

  testWidgets('fills the plate number from a scan, ready to correct', (
    tester,
  ) async {
    final cubit = AccountCubit(
      repository: _FakeProfileRepository(const AccountSnapshot()),
    );
    addTearDown(cubit.close);
    await tester.pumpWidget(_page(cubit));

    tester
        .widget<PlateScanButton>(find.byType(PlateScanButton))
        .onPlateFound('XYZ 987');
    await tester.pump();

    final plate = find.byKey(
      const ValueKey<String>('driver-account-field-Plate number'),
    );
    expect(tester.widget<TextField>(plate).controller?.text, 'XYZ 987');
    await tester.enterText(plate, 'abc 123');
    expect(tester.widget<TextField>(plate).controller?.text, 'ABC 123');
  });
}
