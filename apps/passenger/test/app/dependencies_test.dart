import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maps/maps.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/core/telemetry/background_telemetry.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking_draft/booking_draft_cubit.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

class _MockBackgroundTelemetry extends Mock implements BackgroundTelemetry {}

void main() {
  test('composes app-scope and feature dependencies with deferred expiry', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await SharedPreferences.getInstance();
    final storage = _MockFlutterSecureStorage();
    when(() => storage.delete(key: any(named: 'key'))).thenAnswer((_) async {});
    when(storage.readAll).thenAnswer((_) async => <String, String>{});
    final session = SessionStore(storage: storage);
    await dotenv.load(fileName: '.env', isOptional: true);

    final dependencies = AppDependencies(
      preferences: preferences,
      sessionStore: session,
    );

    expect(dependencies.bookingDraftCubit, isA<BookingDraftCubit>());
    expect(dependencies.sessionBloc, isA<SessionBloc>());
    expect(
      dependencies.locationAccessRepository,
      isA<LocationAccessRepository>(),
    );
    expect(dependencies.locationAccessCubit, isA<LocationAccessCubit>());

    // Feature singletons return the same instance; factories create fresh ones.
    expect(
      identical(
        dependencies.profile.profileCubit,
        dependencies.profile.profileCubit,
      ),
      isTrue,
    );
    final firstSignIn = dependencies.auth.createSignInBloc();
    final secondSignIn = dependencies.auth.createSignInBloc();
    addTearDown(() async {
      await firstSignIn.close();
      await secondSignIn.close();
      await dependencies.sessionBloc.close();
      await dependencies.bookingDraftCubit.close();
      await dependencies.locationAccessCubit.close();
      await dependencies.profile.profileCubit.close();
      await dependencies.realtimeClient.dispose();
      await dependencies.lifecycleCoordinator.dispose();
      await dependencies.networkAvailability.dispose();
    });
    expect(identical(firstSignIn, secondSignIn), isFalse);

    final sessionStore = dependencies.sessionStore;
    await sessionStore.configurePersistence(rememberMe: false);
    await sessionStore.saveActiveRideId('ride-99');

    final sessionBloc = dependencies.sessionBloc
      ..add(
        const SessionAuthenticatedRequested(
          passengerId: '42',
          passengerName: 'Avery',
        ),
      );
    await Future<void>.delayed(Duration.zero);
    expect(sessionBloc.state, isA<AuthenticatedSession>());

    final provider = dependencies.tokenProvider;
    await provider.refreshAccessToken();

    expect(provider.isDeferredExpiryPending, isTrue);
    expect(sessionBloc.state, isA<AuthenticatedSession>());

    await sessionStore.saveActiveRideId('');
    await Future<void>.delayed(Duration.zero);

    expect(provider.isDeferredExpiryPending, isFalse);
    expect(sessionBloc.state, const GuestSession(wasExpired: true));
  });

  test('isolates synchronous failures across sign-out cleanup steps', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await SharedPreferences.getInstance();
    final storage = _MockFlutterSecureStorage();
    when(() => storage.delete(key: any(named: 'key'))).thenAnswer((_) async {});
    when(storage.readAll).thenAnswer((_) async => <String, String>{});
    final session = SessionStore(storage: storage);
    final telemetry = _MockBackgroundTelemetry();
    when(telemetry.stopRideTelemetry).thenAnswer((_) async {});
    await dotenv.load(fileName: '.env', isOptional: true);

    final dependencies = AppDependencies(
      preferences: preferences,
      sessionStore: session,
      backgroundTelemetry: telemetry,
    );
    addTearDown(() async {
      await dependencies.sessionBloc.close();
      await dependencies.bookingDraftCubit.close();
      await dependencies.locationAccessCubit.close();
      await dependencies.profile.profileCubit.close();
      await dependencies.realtimeClient.dispose();
      await dependencies.lifecycleCoordinator.dispose();
      await dependencies.networkAvailability.dispose();
    });

    // Closing BookingBloc causes booking.clearForSignOut() to throw
    // synchronously when dispatching ClearBookingForSignOutEvent.
    await dependencies.booking.bookingBloc.close();
    await session.configurePersistence(rememberMe: false);
    await session.savePassengerId('42');
    await session.saveProfile('42', const {
      'name': 'Avery',
      'email': 'avery@example.com',
    });
    await dependencies.profile.profileCubit.loadProfile(refreshRemote: false);
    expect(dependencies.profile.profileCubit.state.name, 'Avery');

    expect(dependencies.clearUserStateForSignOut, returnsNormally);

    expect(dependencies.profile.profileCubit.state, const ProfileState());
    verify(telemetry.stopRideTelemetry).called(1);
  });
}
