import 'package:bloc_test/bloc_test.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:mapbox_maps_flutter_platform_interface/mapbox_maps_flutter_platform_interface_internal.dart';
import 'package:maps/maps.dart' as maps;
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/booking/booking_routes.dart';
import 'package:passenger/src/features/booking/domain/entities/fare_estimate.dart';
import 'package:passenger/src/features/booking/domain/repositories/fare_repository.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking_draft/booking_draft_cubit.dart';
import 'package:passenger/src/features/booking/presentation/pages/ride_selection_page.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';

class _BookingBloc extends MockBloc<BookingEvent, BookingState>
    implements BookingBloc {}

class _SessionBloc extends MockBloc<SessionEvent, SessionState>
    implements SessionBloc {}

class _ProfileCubit extends MockCubit<ProfileState> implements ProfileCubit {}

class _FareRepository extends Mock implements FareRepository {}

class _LocationRepository extends Mock implements maps.LocationRepository {}

void main() {
  test('a discount refresh keeps an explicit offer above the new minimum', () {
    expect(
      refreshedOfferText(
        currentText: '50.00',
        previousMinimum: 20,
        refreshedMinimum: 16,
      ),
      '50.00',
    );
    expect(
      refreshedOfferText(
        currentText: '20.00',
        previousMinimum: 20,
        refreshedMinimum: 16,
      ),
      '16.00',
    );
    expect(
      refreshedOfferText(
        currentText: '18.00',
        previousMinimum: 16,
        refreshedMinimum: 20,
      ),
      '20.00',
    );
    expect(
      refreshedOfferText(
        currentText: '',
        previousMinimum: null,
        refreshedMinimum: 23,
      ),
      '23.00',
    );
  });

  setUpAll(() => registerFallbackValue(const CancelBookingEvent()));

  testWidgets('opens nearby-driver selection without sending a ride request', (
    tester,
  ) async {
    const destination = maps.Place(
      id: 'dropoff',
      name: 'Charleston Park',
      fullAddress: 'Charleston Park',
      latitude: 37.42,
      longitude: -122.08,
    );
    const fare = FareEstimate(
      baseFare: 20,
      distanceCharge: 5,
      timeCharge: 3.6,
      surgeCharge: 0,
      totalFare: 28.6,
    );
    final booking = _BookingBloc();
    final session = _SessionBloc();
    final profile = _ProfileCubit();
    final fares = _FareRepository();
    final locations = _LocationRepository();
    final drafts = BookingDraftCubit();
    addTearDown(drafts.close);
    when(() => booking.state).thenReturn(const BookingInitial());
    when(() => booking.hasActiveBooking).thenReturn(false);
    when(() => booking.hasActiveDriverSearch).thenReturn(false);
    when(() => session.state)
        .thenReturn(const AuthenticatedSession(passengerId: '1'));
    when(() => profile.state).thenReturn(const ProfileState());
    when(() => profile.loadProfile(refreshRemote: any(named: 'refreshRemote')))
        .thenAnswer((_) async {});
    when(() => locations.getRoute(body: any(named: 'body'))).thenAnswer(
      (_) async => const maps.Route(
        polylinePoints: [],
        distanceKm: 1.234,
        durationSeconds: 321,
      ),
    );
    when(
      () => fares.estimateFare(
        distanceKm: any(named: 'distanceKm'),
        durationMinutes: any(named: 'durationMinutes'),
        originLatitude: any(named: 'originLatitude'),
        originLongitude: any(named: 'originLongitude'),
        destinationLatitude: any(named: 'destinationLatitude'),
        destinationLongitude: any(named: 'destinationLongitude'),
      ),
    ).thenAnswer((_) async => const Ok(fare));
    MapboxMapsFlutterPlatform.instance = _MapPlatform();
    await maps.MapProvider.initialize(
      nativeService: maps.MapNativeService(
        placeServiceBaseUri: Uri.parse('http://test.local'),
        apiClient: locations,
      ),
    );
    maps.MapProvider.clearLookupCaches();
    final submitted = <BookingEvent>[];
    when(() => booking.add(any())).thenAnswer(
      (invocation) =>
          submitted.add(invocation.positionalArguments.single as BookingEvent),
    );
    FindingDriverRouteExtra? searchPayload;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => MultiBlocProvider(
            providers: [
              BlocProvider<BookingBloc>.value(value: booking),
              BlocProvider<SessionBloc>.value(value: session),
              BlocProvider<ProfileCubit>.value(value: profile),
              BlocProvider<BookingDraftCubit>.value(value: drafts),
            ],
            child: RideSelectionPage(
              destination: destination,
              fareRepository: fares,
              pickupLatitude: 37.4,
              pickupLongitude: -122.1,
              pickupAddress: 'Mountain View',
              initialTipAmount: 10,
              initialNotes: 'Near the entrance',
            ),
          ),
        ),
        GoRoute(
          path: const FindingDriverRoute().location,
          builder: (_, state) {
            searchPayload = state.extra! as FindingDriverRouteExtra;
            expect(submitted.whereType<StartOpenBookingEvent>(), isEmpty);
            return const Scaffold(body: Text('Driver search'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.main, routerConfig: router),
    );
    await tester.pumpAndSettle();
    final book = find.byKey(const ValueKey('book-directly-button'));
    await tester.tap(book);
    await tester.tap(book);
    await tester.pumpAndSettle();
    expect(submitted.whereType<StartOpenBookingEvent>(), isEmpty);
    expect(submitted.whereType<StartDirectBookingEvent>(), isEmpty);
    expect(searchPayload!.fare, closeTo(38.6, 0.001));
    expect(searchPayload!.passengerNote, 'Near the entrance');
    expect(searchPayload!.pickupLat, 37.4);
    expect(searchPayload!.pickupLng, -122.1);
    expect(searchPayload!.distanceKm, 1.234);
    expect(searchPayload!.durationMinutes, 321 / 60);
    expect(find.text('Driver search'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('books with the place name when no pickup address is given', (
    tester,
  ) async {
    const destination = maps.Place(
      id: 'dropoff',
      name: 'Charleston Park',
      fullAddress: 'Charleston Park',
      latitude: 37.42,
      longitude: -122.08,
    );
    const fare = FareEstimate(
      baseFare: 20,
      distanceCharge: 5,
      timeCharge: 3.6,
      surgeCharge: 0,
      totalFare: 28.6,
    );
    final booking = _BookingBloc();
    final session = _SessionBloc();
    final profile = _ProfileCubit();
    final fares = _FareRepository();
    final locations = _LocationRepository();
    final drafts = BookingDraftCubit();
    addTearDown(drafts.close);
    when(() => booking.state).thenReturn(const BookingInitial());
    when(() => booking.hasActiveBooking).thenReturn(false);
    when(() => booking.hasActiveDriverSearch).thenReturn(false);
    when(() => session.state)
        .thenReturn(const AuthenticatedSession(passengerId: '1'));
    when(() => profile.state).thenReturn(const ProfileState());
    when(() => profile.loadProfile(refreshRemote: any(named: 'refreshRemote')))
        .thenAnswer((_) async {});
    when(() => locations.getRoute(body: any(named: 'body'))).thenAnswer(
      (_) async => const maps.Route(
        polylinePoints: [],
        distanceKm: 1.234,
        durationSeconds: 321,
      ),
    );
    when(
      () => fares.estimateFare(
        distanceKm: any(named: 'distanceKm'),
        durationMinutes: any(named: 'durationMinutes'),
        originLatitude: any(named: 'originLatitude'),
        originLongitude: any(named: 'originLongitude'),
        destinationLatitude: any(named: 'destinationLatitude'),
        destinationLongitude: any(named: 'destinationLongitude'),
      ),
    ).thenAnswer((_) async => const Ok(fare));
    MapboxMapsFlutterPlatform.instance = _MapPlatform();
    await maps.MapProvider.initialize(
      nativeService: maps.MapNativeService(
        placeServiceBaseUri: Uri.parse('http://test.local'),
        apiClient: locations,
      ),
    );
    maps.MapProvider.clearLookupCaches();
    when(() => booking.add(any())).thenReturn(null);
    FindingDriverRouteExtra? searchPayload;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => MultiBlocProvider(
            providers: [
              BlocProvider<BookingBloc>.value(value: booking),
              BlocProvider<SessionBloc>.value(value: session),
              BlocProvider<ProfileCubit>.value(value: profile),
              BlocProvider<BookingDraftCubit>.value(value: drafts),
            ],
            child: RideSelectionPage(
              destination: destination,
              fareRepository: fares,
              pickupLatitude: 37.4,
              pickupLongitude: -122.1,
              placeFromCoordinates: (_, _) async => const maps.Place(
                id: 'pickup',
                name: 'City Hall',
                fullAddress: 'City Hall, Mountain View',
                latitude: 37.4,
                longitude: -122.1,
              ),
            ),
          ),
        ),
        GoRoute(
          path: const FindingDriverRoute().location,
          builder: (_, state) {
            searchPayload = state.extra! as FindingDriverRouteExtra;
            return const Scaffold(body: Text('Driver search'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.main, routerConfig: router),
    );
    await tester.pumpAndSettle();
    expect(find.text('City Hall'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('book-directly-button')));
    await tester.pumpAndSettle();
    expect(searchPayload!.pickupAddress, 'City Hall');
    expect(tester.takeException(), isNull);
  });

  testWidgets('prices the fare again when more people are riding', (
    tester,
  ) async {
    const destination = maps.Place(
      id: 'dropoff',
      name: 'Charleston Park',
      fullAddress: 'Charleston Park',
      latitude: 37.42,
      longitude: -122.08,
    );
    const fare = FareEstimate(
      baseFare: 20,
      distanceCharge: 5,
      timeCharge: 3.6,
      surgeCharge: 0,
      totalFare: 28.6,
    );
    final booking = _BookingBloc();
    final session = _SessionBloc();
    final profile = _ProfileCubit();
    final fares = _FareRepository();
    final locations = _LocationRepository();
    final drafts = BookingDraftCubit();
    addTearDown(drafts.close);
    when(() => booking.state).thenReturn(const BookingInitial());
    when(() => booking.hasActiveBooking).thenReturn(false);
    when(() => booking.hasActiveDriverSearch).thenReturn(false);
    when(() => session.state)
        .thenReturn(const AuthenticatedSession(passengerId: '1'));
    when(() => profile.state).thenReturn(const ProfileState());
    when(() => profile.loadProfile(refreshRemote: any(named: 'refreshRemote')))
        .thenAnswer((_) async {});
    when(() => locations.getRoute(body: any(named: 'body'))).thenAnswer(
      (_) async => const maps.Route(
        polylinePoints: [],
        distanceKm: 1.234,
        durationSeconds: 321,
      ),
    );
    when(
      () => fares.estimateFare(
        distanceKm: any(named: 'distanceKm'),
        durationMinutes: any(named: 'durationMinutes'),
        originLatitude: any(named: 'originLatitude'),
        originLongitude: any(named: 'originLongitude'),
        destinationLatitude: any(named: 'destinationLatitude'),
        destinationLongitude: any(named: 'destinationLongitude'),
        passengerCount: any(named: 'passengerCount'),
      ),
    ).thenAnswer((invocation) async {
      final people = invocation.namedArguments[#passengerCount] as int;
      return Ok(
        fare.copyWith(
          totalFare: fare.totalFare * people,
          passengerCount: people,
        ),
      );
    });
    MapboxMapsFlutterPlatform.instance = _MapPlatform();
    await maps.MapProvider.initialize(
      nativeService: maps.MapNativeService(
        placeServiceBaseUri: Uri.parse('http://test.local'),
        apiClient: locations,
      ),
    );
    maps.MapProvider.clearLookupCaches();
    when(() => booking.add(any())).thenReturn(null);
    FindingDriverRouteExtra? searchPayload;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => MultiBlocProvider(
            providers: [
              BlocProvider<BookingBloc>.value(value: booking),
              BlocProvider<SessionBloc>.value(value: session),
              BlocProvider<ProfileCubit>.value(value: profile),
              BlocProvider<BookingDraftCubit>.value(value: drafts),
            ],
            child: RideSelectionPage(
              destination: destination,
              fareRepository: fares,
              pickupLatitude: 37.4,
              pickupLongitude: -122.1,
              pickupAddress: 'Mountain View',
            ),
          ),
        ),
        GoRoute(
          path: const FindingDriverRoute().location,
          builder: (_, state) {
            searchPayload = state.extra! as FindingDriverRouteExtra;
            return const Scaffold(body: Text('Driver search'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.main, routerConfig: router),
    );
    await tester.pumpAndSettle();
    final add = find.byKey(const ValueKey('passenger-count-add'));
    await tester.tap(add);
    await tester.pumpAndSettle();
    await tester.tap(add);
    await tester.pumpAndSettle();

    expect(find.text('3 people'), findsOneWidget);
    expect(find.bySemanticsLabel('₱85.80'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('passenger-count-remove')));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('₱57.20'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('book-directly-button')));
    await tester.pumpAndSettle();
    expect(searchPayload!.passengerCount, 2);
    expect(searchPayload!.fare, closeTo(57.2, 0.001));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'blocks booking and informs passenger when a request is already in progress',
    (tester) async {
      const destination = maps.Place(
        id: 'dropoff',
        name: 'Charleston Park',
        fullAddress: 'Charleston Park',
        latitude: 37.42,
        longitude: -122.08,
      );
      const fare = FareEstimate(
        baseFare: 20,
        distanceCharge: 5,
        timeCharge: 3.6,
        surgeCharge: 0,
        totalFare: 28.6,
      );
      final booking = _BookingBloc();
      final session = _SessionBloc();
      final profile = _ProfileCubit();
      final fares = _FareRepository();
      final locations = _LocationRepository();
      final drafts = BookingDraftCubit();
      addTearDown(drafts.close);
      when(() => booking.state).thenReturn(
        const BookingOffersReceived(
          offers: [],
          isDirect: true,
          sessionId: 'active-1',
        ),
      );
      when(() => booking.hasActiveBooking).thenReturn(true);
      when(() => booking.hasActiveDriverSearch).thenReturn(true);
      when(() => session.state)
          .thenReturn(const AuthenticatedSession(passengerId: '1'));
      when(() => profile.state).thenReturn(const ProfileState());
      when(
        () => profile.loadProfile(refreshRemote: any(named: 'refreshRemote')),
      ).thenAnswer((_) async {});
      when(() => locations.getRoute(body: any(named: 'body'))).thenAnswer(
        (_) async => const maps.Route(
          polylinePoints: [],
          distanceKm: 1.234,
          durationSeconds: 321,
        ),
      );
      when(
        () => fares.estimateFare(
          distanceKm: any(named: 'distanceKm'),
          durationMinutes: any(named: 'durationMinutes'),
          originLatitude: any(named: 'originLatitude'),
          originLongitude: any(named: 'originLongitude'),
          destinationLatitude: any(named: 'destinationLatitude'),
          destinationLongitude: any(named: 'destinationLongitude'),
        ),
      ).thenAnswer((_) async => const Ok(fare));
      MapboxMapsFlutterPlatform.instance = _MapPlatform();
      await maps.MapProvider.initialize(
        nativeService: maps.MapNativeService(
          placeServiceBaseUri: Uri.parse('http://test.local'),
          apiClient: locations,
        ),
      );
      maps.MapProvider.clearLookupCaches();

      var findingOpened = false;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => MultiBlocProvider(
              providers: [
                BlocProvider<BookingBloc>.value(value: booking),
                BlocProvider<SessionBloc>.value(value: session),
                BlocProvider<ProfileCubit>.value(value: profile),
                BlocProvider<BookingDraftCubit>.value(value: drafts),
              ],
              child: RideSelectionPage(
                destination: destination,
                fareRepository: fares,
                pickupLatitude: 37.4,
                pickupLongitude: -122.1,
                pickupAddress: 'Mountain View',
              ),
            ),
          ),
          GoRoute(
            path: const FindingDriverRoute().location,
            builder: (_, _) {
              findingOpened = true;
              return const Scaffold(body: Text('Driver search'));
            },
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.main, routerConfig: router),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('book-directly-button')));
      await tester.pumpAndSettle();

      expect(findingOpened, isFalse);
      expect(
        find.text('You already have a booking request in progress.'),
        findsOneWidget,
      );
      expect(find.text('View'), findsOneWidget);
    },
  );

  testWidgets(
    'explains a destination saved at the pickup instead of a route error',
    (tester) async {
      const destination = maps.Place(
        id: 'saved_home',
        name: 'Home',
        fullAddress: 'Mountain View',
        latitude: 37.4,
        longitude: -122.1,
      );
      final booking = _BookingBloc();
      final session = _SessionBloc();
      final profile = _ProfileCubit();
      final fares = _FareRepository();
      final locations = _LocationRepository();
      final drafts = BookingDraftCubit();
      addTearDown(drafts.close);
      when(() => booking.state).thenReturn(const BookingInitial());
      when(() => booking.hasActiveBooking).thenReturn(false);
      when(() => booking.hasActiveDriverSearch).thenReturn(false);
      when(() => session.state)
          .thenReturn(const AuthenticatedSession(passengerId: '1'));
      when(() => profile.state).thenReturn(const ProfileState());
      when(
        () => profile.loadProfile(refreshRemote: any(named: 'refreshRemote')),
      ).thenAnswer((_) async {});
      MapboxMapsFlutterPlatform.instance = _MapPlatform();
      await maps.MapProvider.initialize(
        nativeService: maps.MapNativeService(
          placeServiceBaseUri: Uri.parse('http://test.local'),
          apiClient: locations,
        ),
      );
      maps.MapProvider.clearLookupCaches();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<BookingBloc>.value(value: booking),
              BlocProvider<SessionBloc>.value(value: session),
              BlocProvider<ProfileCubit>.value(value: profile),
              BlocProvider<BookingDraftCubit>.value(value: drafts),
            ],
            child: RideSelectionPage(
              destination: destination,
              fareRepository: fares,
              pickupLatitude: 37.4001,
              pickupLongitude: -122.1001,
              pickupAddress: 'Mountain View',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(destinationAtPickupMessage), findsOneWidget);
      expect(find.text('Unable to find a route for this trip.'), findsNothing);
      expect(find.text('Try again'), findsNothing);
      verifyNever(() => locations.getRoute(body: any(named: 'body')));
      expect(tester.takeException(), isNull);
    },
  );
}

final class _MapPlatform extends MapboxMapsFlutterPlatform {
  @override
  Widget buildView({
    required String styleUri,
    PlatformMapCreatedCallback? onMapCreated,
    ViewportState? viewport,
    ViewportTransition? viewportTransition,
    void Function(bool)? viewportTransitionCompletion,
    void Function(MapEvent)? onMapEvent,
    MapOptions? mapOptions,
    bool? textureView,
    // ignore: experimental_member_use
    required AndroidPlatformViewHostingMode androidHostingMode,
    Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers,
    bool? isOpaque = true,
  }) {
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => onMapEvent?.call(
        MapLoadedEventData(
          timeInterval: EventTimeInterval(
            begin: DateTime.utc(2026),
            end: DateTime.utc(2026),
          ),
        ),
      ),
    );
    return const SizedBox.expand();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
