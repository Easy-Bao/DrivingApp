import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:passenger/src/features/profile/presentation/pages/profile_info_page.dart';

class MockProfileCubit extends MockCubit<ProfileState>
    implements ProfileCubit {}

class MockSessionBloc extends MockBloc<SessionEvent, SessionState>
    implements SessionBloc {}

void main() {
  late MockProfileCubit profileCubit;
  late MockSessionBloc sessionBloc;

  setUp(() {
    profileCubit = MockProfileCubit();
    sessionBloc = MockSessionBloc();
    when(() => profileCubit.state).thenReturn(
      const ProfileState(
        name: 'Test Passenger',
        phone: '+639170000001',
        email: 'passenger@example.com',
        address: 'Legacy fixed address',
        gender: 'Female',
      ),
    );
    when(() => sessionBloc.state)
        .thenReturn(const AuthenticatedSession(passengerId: 'passenger-1'));
    when(
      () => profileCubit.updateProfile(
        name: any(named: 'name'),
        address: any(named: 'address'),
        gender: any(named: 'gender'),
        avatarPath: any(named: 'avatarPath'),
      ),
    ).thenAnswer((_) async => true);
  });

  Widget buildSubject({
    Future<XFile?> Function(ImageSource source)? pickPhoto,
  }) {
    return MaterialApp(
      theme: AppTheme.main,
      home: MultiBlocProvider(
        providers: [
          BlocProvider<ProfileCubit>.value(value: profileCubit),
          BlocProvider<SessionBloc>.value(value: sessionBloc),
        ],
        child: ProfileInfoPage(pickPhoto: pickPhoto),
      ),
    );
  }

  testWidgets('keeps personal details visible without a refresh bar', (
    tester,
  ) async {
    final cachedProfile = profileCubit.state;
    final states = StreamController<ProfileState>();
    addTearDown(states.close);
    whenListen(
      profileCubit,
      states.stream,
      initialState: const ProfileState(isLoading: true),
    );

    await tester.pumpWidget(buildSubject());
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    states.add(cachedProfile.copyWith(isLoading: true));
    await tester.pump();
    expect(find.text('Test Passenger'), findsWidgets);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('is editable immediately and reveals Save only after a change', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject());

    expect(find.text('Edit'), findsNothing);
    expect(find.text('Address'), findsNothing);
    expect(find.text('+63 917 000 0001'), findsOneWidget);
    expect(find.text('Female'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('passenger-profile-save')),
      findsNothing,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('passenger-profile-field-Full Name')),
      'Updated Passenger',
    );
    await tester.pump();

    expect(
      find.byKey(const ValueKey<String>('passenger-profile-save')),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('saves the edited profile without a logout action', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject());
    await tester.enterText(
      find.byKey(const ValueKey<String>('passenger-profile-field-Full Name')),
      'Updated Passenger',
    );
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey<String>('passenger-profile-save')),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));

    verify(
      () => profileCubit.updateProfile(
        name: 'Updated Passenger',
        address: 'Legacy fixed address',
        gender: 'Female',
        avatarPath: '',
      ),
    ).called(1);

    expect(
      find.byKey(const ValueKey<String>('passenger-profile-logout')),
      findsNothing,
    );
  });

  testWidgets('shows confirmation feedback when saving succeeds', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject());
    await tester.enterText(
      find.byKey(const ValueKey<String>('passenger-profile-field-Full Name')),
      'Updated Passenger',
    );
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey<String>('passenger-profile-save')),
    );
    await tester.pump();

    expect(find.text('Profile updated.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets(
    'fits narrow large-text viewports cleanly when unsaved actions appear',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.8)),
            child: child!,
          ),
          home: MultiBlocProvider(
            providers: [
              BlocProvider<ProfileCubit>.value(value: profileCubit),
              BlocProvider<SessionBloc>.value(value: sessionBloc),
            ],
            child: const ProfileInfoPage(),
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const ValueKey<String>('passenger-profile-field-Full Name')),
        'Alex Rivera',
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('passenger-profile-save')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('passenger-profile-discard')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('camera action adds a photo draft and reveals Save', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildSubject(pickPhoto: (_) async => XFile('/tmp/passenger-profile.png')),
    );

    expect(
      find.byKey(const ValueKey<String>('passenger-profile-camera')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('passenger-profile-camera')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('passenger-photo-library')),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();

    expect(
      find.byKey(const ValueKey<String>('passenger-profile-save')),
      findsOneWidget,
    );
  });

  testWidgets('rejects photo uploads exceeding 2 MB', (tester) async {
    await tester.pumpWidget(
      buildSubject(
        pickPhoto: (_) async =>
            XFile.fromData(Uint8List(3 * 1024 * 1024), path: ''),
      ),
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('passenger-profile-camera')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('passenger-photo-library')),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();

    expect(find.text('Choose a photo up to 2 MB.'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('passenger-profile-save')),
      findsNothing,
    );
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('keeps the redesigned profile form inside a narrow viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildSubject());

    expect(find.text('Personal details'), findsOneWidget);
    expect(find.text('Profile Info'), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('passenger-profile-info-scroll')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows email and phone as read-only text, not inputs', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject());

    final phone = tester.widget<Text>(
      find.byKey(const ValueKey<String>('passenger-profile-phone-number')),
    );
    expect(phone.data, '+63 917 000 0001');
    final email = tester.widget<Text>(
      find.byKey(const ValueKey<String>('passenger-profile-field-Email')),
    );
    expect(email.data, 'passenger@example.com');
    expect(
      find.descendant(
        of: find.byKey(
          const ValueKey<String>('passenger-profile-contact-card'),
        ),
        matching: find.byType(TextField),
      ),
      findsNothing,
    );
  });

  testWidgets('labels missing contact details instead of sample values', (
    tester,
  ) async {
    when(() => profileCubit.state)
        .thenReturn(const ProfileState(name: 'Test Passenger'));

    await tester.pumpWidget(buildSubject());

    expect(find.text('Not added'), findsNWidgets(2));
    expect(find.text('917 000 0001'), findsNothing);
    expect(find.text('name@example.com'), findsNothing);
  });

  testWidgets(
    'separates editable profile fields from verified contact details cleanly',
    (tester) async {
      await tester.pumpWidget(buildSubject());

      expect(find.text('PROFILE'), findsOneWidget);
      expect(find.text('CONTACT'), findsOneWidget);
      expect(find.text('Verified'), findsNothing);
      expect(
        find.text(
          "Your mobile number and email are linked to your sign-in and can't "
          'be changed here.',
        ),
        findsOneWidget,
      );
      expect(find.text('Change photo'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('passenger-profile-editable-card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('passenger-profile-contact-card')),
        findsOneWidget,
      );
      expect(find.byType(AppSurfaceCard), findsNWidgets(2));
    },
  );

  testWidgets('updates avatar initials live and discards unsaved edits', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject());

    await tester.enterText(
      find.byKey(const ValueKey<String>('passenger-profile-field-Full Name')),
      'Alex Rivera',
    );
    await tester.pump();

    expect(find.text('Alex Rivera'), findsOneWidget);
    expect(find.text('AR'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('passenger-profile-discard')),
      findsOneWidget,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('passenger-profile-discard')),
    );
    await tester.pump();

    expect(find.text('Test Passenger'), findsOneWidget);
    expect(find.text('TP'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('passenger-profile-save')),
      findsNothing,
    );
  });

  testWidgets(
    'resolves full name from session rather than displaying email when profile name is an email',
    (tester) async {
      when(() => profileCubit.state).thenReturn(
        const ProfileState(
          name: 'passenger@example.com',
          phone: '+639170000001',
          email: 'passenger@example.com',
          gender: 'Female',
        ),
      );
      when(() => sessionBloc.state).thenReturn(
        const AuthenticatedSession(
          passengerId: 'passenger-1',
          passengerName: 'Jane Doe',
        ),
      );

      await tester.pumpWidget(buildSubject());

      final nameFinder = find.byKey(
        const ValueKey<String>('passenger-profile-field-Full Name'),
      );
      final textField = tester.widget<TextField>(nameFinder);
      expect(textField.controller?.text, 'Jane Doe');
      expect(find.text('JD'), findsOneWidget);
    },
  );

  testWidgets('disables OS touch splash and validates empty name inline', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject());

    final cameraInkWell = tester.widget<InkWell>(
      find.byKey(const ValueKey<String>('passenger-profile-camera')),
    );
    expect(cameraInkWell.enableFeedback, isFalse);
    expect(cameraInkWell.splashFactory, NoSplash.splashFactory);

    await tester.enterText(
      find.byKey(const ValueKey<String>('passenger-profile-field-Full Name')),
      '   ',
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey<String>('passenger-profile-save')),
    );
    await tester.pump();

    expect(find.text('Enter your name.'), findsOneWidget);
    verifyNever(
      () => profileCubit.updateProfile(
        name: any(named: 'name'),
        address: any(named: 'address'),
        gender: any(named: 'gender'),
        avatarPath: any(named: 'avatarPath'),
      ),
    );
  });

  testWidgets('confirms discarding unsaved edits with shared confirm dialog', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<ProfileCubit>.value(value: profileCubit),
            BlocProvider<SessionBloc>.value(value: sessionBloc),
          ],
          child: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MultiBlocProvider(
                      providers: [
                        BlocProvider<ProfileCubit>.value(value: profileCubit),
                        BlocProvider<SessionBloc>.value(value: sessionBloc),
                      ],
                      child: const ProfileInfoPage(),
                    ),
                  ),
                ),
                child: const Text('Open profile'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open profile'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('passenger-profile-field-Full Name')),
      'Unsaved Name',
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(AppConfirmDialog), findsOneWidget);
    expect(find.text('Discard unsaved changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Personal details'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('passenger-profile-discard-confirm')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Open profile'), findsOneWidget);
  });

  testWidgets('asks whether to take a photo or choose one', (tester) async {
    final sources = <ImageSource>[];
    await tester.pumpWidget(
      buildSubject(
        pickPhoto: (source) async {
          sources.add(source);
          return null;
        },
      ),
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('passenger-profile-camera')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('passenger-photo-take')),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey<String>('passenger-profile-camera')),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(sources, [ImageSource.camera]);
    expect(
      find.byKey(const ValueKey<String>('passenger-profile-save')),
      findsNothing,
    );
  });

  testWidgets('hides View profile picture when no profile photo exists', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject());

    await tester.tap(
      find.byKey(const ValueKey<String>('passenger-profile-camera')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('passenger-photo-view')),
      findsNothing,
    );
    expect(find.text('View profile picture'), findsNothing);
    expect(find.text('Take photo'), findsOneWidget);
    expect(find.text('Choose from library'), findsOneWidget);
  });

  testWidgets(
    'offers View profile picture for a saved avatar and opens the full-screen viewer',
    (tester) async {
      final validPng = AvatarImage(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
        ),
        version: 1,
      );
      when(() => profileCubit.state).thenReturn(
        ProfileState(
          name: 'Test Passenger',
          phone: '+639170000001',
          email: 'passenger@example.com',
          gender: 'Female',
          avatar: validPng,
        ),
      );

      await tester.pumpWidget(buildSubject());

      await tester.tap(
        find.byKey(const ValueKey<String>('passenger-profile-avatar')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('passenger-photo-view')),
        findsOneWidget,
      );
      expect(find.text('View profile picture'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey<String>('passenger-photo-view')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      final sourceVisibilityDuringView = tester.widget<Visibility>(
        find
            .ancestor(
              of: find.byKey(
                const ValueKey<String>('passenger-profile-avatar'),
                skipOffstage: false,
              ),
              matching: find.byType(Visibility),
            )
            .first,
      );
      expect(sourceVisibilityDuringView.visible, isFalse);

      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('passenger-photo-viewer')),
        findsOneWidget,
      );
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(find.text('Profile picture'), findsOneWidget);

      final closeButton = tester.widget<IconButton>(
        find.byKey(const ValueKey<String>('passenger-photo-viewer-close')),
      );
      expect(
        closeButton.style?.backgroundColor?.resolve(<WidgetState>{}),
        Colors.transparent,
      );

      final viewerRect = tester.getRect(
        find.byKey(const ValueKey<String>('passenger-photo-viewer')),
      );
      final circleFinder = find.byKey(
        const ValueKey<String>('passenger-photo-viewer-circle'),
      );
      expect(circleFinder, findsOneWidget);
      expect(
        find.descendant(of: circleFinder, matching: find.byType(ClipOval)),
        findsOneWidget,
      );
      final circleRect = tester.getRect(circleFinder);
      expect(circleRect.width, closeTo(circleRect.height, 0.5));
      expect(circleRect.width, greaterThanOrEqualTo(240));
      expect(circleRect.center.dx, closeTo(viewerRect.center.dx, 0.5));
      expect(circleRect.center.dy, closeTo(viewerRect.center.dy, 0.5));

      // The first match is the full-size photo; a cached-avatar preview may
      // sit inside it until the photo decodes.
      final photoImage = tester.widget<Image>(
        find.descendant(of: circleFinder, matching: find.byType(Image)).first,
      );
      expect(photoImage.fit, BoxFit.cover);

      await tester.tap(
        find.byKey(const ValueKey<String>('passenger-photo-viewer-close')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      final sourceVisibilityDuringDismiss = tester.widget<Visibility>(
        find
            .ancestor(
              of: find.byKey(
                const ValueKey<String>('passenger-profile-avatar'),
                skipOffstage: false,
              ),
              matching: find.byType(Visibility),
            )
            .first,
      );
      expect(sourceVisibilityDuringDismiss.visible, isFalse);

      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('passenger-photo-viewer')),
        findsNothing,
      );
      final sourceVisibilityAfterDismiss = tester.widget<Visibility>(
        find
            .ancestor(
              of: find.byKey(
                const ValueKey<String>('passenger-profile-avatar'),
              ),
              matching: find.byType(Visibility),
            )
            .first,
      );
      expect(sourceVisibilityAfterDismiss.visible, isTrue);
      expect(find.text('Personal details'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('passenger-profile-save')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'enables View profile picture immediately after picking a new draft photo',
    (tester) async {
      await tester.pumpWidget(
        buildSubject(
          pickPhoto: (_) async => XFile('/tmp/passenger-profile-draft.png'),
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('passenger-profile-camera')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('passenger-photo-library')),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('passenger-profile-camera')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('passenger-photo-view')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('passenger-photo-view')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('passenger-photo-viewer')),
        findsOneWidget,
      );
    },
  );
}
