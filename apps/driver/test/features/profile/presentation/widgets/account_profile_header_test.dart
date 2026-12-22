import 'dart:convert';
import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/account_snapshot.dart';
import 'package:driver/src/features/profile/domain/repositories/document_repository.dart';
import 'package:driver/src/features/profile/presentation/bloc/photo/driver_photo_cubit.dart';
import 'package:driver/src/features/profile/presentation/widgets/account_profile_header.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

class _Documents extends Mock implements DocumentRepository {}

class _PhotoCubit extends DriverPhotoCubit {
  _PhotoCubit() : super(_Documents());

  void show(Uint8List bytes) => emit(bytes);
}

final _photo = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

void main() {
  Future<void> show(WidgetTester tester, AccountSnapshot account) =>
      tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: Scaffold(
            body: AccountProfileHeader(account: account, onTap: () {}),
          ),
        ),
      );

  testWidgets('shows the email instead of asking for a missing number', (
    tester,
  ) async {
    await show(
      tester,
      const AccountSnapshot(name: 'Bao Driver', email: 'bao@example.com'),
    );

    expect(find.text('bao@example.com'), findsOneWidget);
    expect(find.text('Add your mobile number'), findsNothing);
  });

  testWidgets('shows the phone number when there is one', (tester) async {
    await show(
      tester,
      const AccountSnapshot(
        name: 'Bao Driver',
        phone: '+639170000001',
        email: 'bao@example.com',
      ),
    );

    expect(find.text('+639170000001'), findsOneWidget);
    expect(find.text('bao@example.com'), findsNothing);
  });

  testWidgets('shows the photo when there is one and initials when not', (
    tester,
  ) async {
    final cubit = _PhotoCubit();
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider<DriverPhotoCubit>.value(
        value: cubit,
        child: MaterialApp(
          theme: AppTheme.main,
          home: Scaffold(
            body: AccountProfileHeader(
              account: const AccountSnapshot(name: 'Bao Driver'),
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    final photo = find.byKey(const ValueKey<String>('driver-photo'));
    expect(find.text('BD'), findsOneWidget);
    expect(photo, findsNothing);

    cubit.show(_photo);
    await tester.pump();
    expect(photo, findsOneWidget);
    expect(find.text('BD'), findsNothing);
  });

  testWidgets('exposes semantic tap activation for screen readers', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var tapped = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: Scaffold(
          body: AccountProfileHeader(
            account: const AccountSnapshot(
              name: 'Bao Driver',
              email: 'bao@example.com',
            ),
            onTap: () => tapped++,
          ),
        ),
      ),
    );

    tester.semantics.tap(
      find.semantics.byLabel('Bao Driver. View personal details'),
    );
    await tester.pump();

    expect(tapped, 1);
    semantics.dispose();
  });
}
