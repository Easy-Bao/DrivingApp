import 'dart:async';
import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:core_domain/core_domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:maps/maps.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/booking/booking.dart';
import 'package:passenger/src/features/booking/domain/entities/bid_session_trip.dart';
import 'package:passenger/src/features/booking/domain/entities/booking_offer.dart';
import 'package:passenger/src/features/booking/domain/entities/booking_session_request.dart';
import 'package:passenger/src/features/booking/domain/repositories/booking_repository.dart';
import 'package:passenger/src/features/booking/domain/repositories/driver_repository.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';
import 'package:passenger/src/features/driver_profile/domain/entities/driver_profile_stats.dart';
import 'package:passenger/src/features/driver_profile/domain/repositories/driver_profile_repository.dart';

class MockDriverRepo extends Mock implements DriverRepository {}

class MockBookingRepository extends Mock implements BookingRepository {}

class MockDriverProfileRepository extends Mock
    implements DriverProfileRepository {}

class FakeBookingSessionRequest extends Fake implements BookingSessionRequest {}

class MockSecureSessionService extends Mock implements SessionStore {}

class _LiveSocket implements RealtimeSocketConnector, RealtimeSocket {
  final _messages = StreamController<Object?>();

  void send(Map<String, Object?> event) => _messages.add(jsonEncode(event));

  @override
  Future<RealtimeSocket> connect(
    Uri uri, {
    required Map<String, String> headers,
  }) async => this;

  @override
  Stream<Object?> get messages => _messages.stream;

  @override
  Future<void> close() => _messages.close();
}

BookingBloc _makeBookingBloc({
  required DriverRepository driverRepo,
  required BookingRepository bookingRepository,
  required DriverProfileRepository driverProfileRepository,
  required SessionStore secureSessionService,
  AppLifecycleCoordinator? lifecycleCoordinator,
  int nearestDriverMaxAttempts = 5,
  Duration nearestDriverRetryDelay = const Duration(seconds: 2),
  Duration offerRefreshInterval = const Duration(seconds: 3),
  Duration nearbyDriverSearchTimeout =
      BookingBloc.defaultNearbyDriverSearchTimeout,
  Duration nearbyDriverEmptyPollInterval =
      BookingBloc.defaultNearbyDriverEmptyPollInterval,
  Duration nearbyDriverActivePollInterval =
      BookingBloc.defaultNearbyDriverActivePollInterval,
  DateTime Function()? now,
  RealtimeWebSocketClient? realtimeClient,
}) => BookingBloc(
  realtimeClient: realtimeClient,
  driverRepository: driverRepo,
  bookingRepository: bookingRepository,
  driverProfileRepository: driverProfileRepository,
  secureSessionService: secureSessionService,
  lifecycleCoordinator: lifecycleCoordinator ?? AppLifecycleCoordinator(),
  nearestDriverMaxAttempts: nearestDriverMaxAttempts,
  nearestDriverRetryDelay: nearestDriverRetryDelay,
  offerRefreshInterval: offerRefreshInterval,
  nearbyDriverSearchTimeout: nearbyDriverSearchTimeout,
  nearbyDriverEmptyPollInterval: nearbyDriverEmptyPollInterval,
  nearbyDriverActivePollInterval: nearbyDriverActivePollInterval,
  now: now,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() => registerFallbackValue(FakeBookingSessionRequest()));

  late MockDriverRepo driverRepo;
  late MockBookingRepository bookingRepository;
  late MockDriverProfileRepository driverProfileRepository;
  late MockSecureSessionService secureSessionService;
  PendingBidSessionCreation? pendingCreation;
  String? pendingCancellationId;

  setUp(() {
    driverRepo = MockDriverRepo();
    when(
      () => driverRepo.continueSearchInBackground(
        lat: any(named: 'lat'),
        lng: any(named: 'lng'),
      ),
    ).thenAnswer((_) async {});
    when(() => driverRepo.stopBackgroundSearch()).thenAnswer((_) async {});
    bookingRepository = MockBookingRepository();
    driverProfileRepository = MockDriverProfileRepository();
    secureSessionService = MockSecureSessionService();
    pendingCreation = null;
    pendingCancellationId = null;
    when(() => secureSessionService.readPassengerId())
        .thenAnswer((_) async => 'pass-001');
    when(() => secureSessionService.readActiveRideId())
        .thenAnswer((_) async => null);
    when(() => secureSessionService.readActiveBidSessionId())
        .thenAnswer((_) async => null);
    when(() => secureSessionService.readPendingBidSessionCreation())
        .thenAnswer((_) async => pendingCreation);
    when(() => secureSessionService.readPendingBidSessionCancellationId())
        .thenAnswer((_) async => pendingCancellationId);
    when(
      () => secureSessionService.savePendingBidSessionCreation(
        idempotencyKey: any(named: 'idempotencyKey'),
        requestPayload: any(named: 'requestPayload'),
        cancelRequested: any(named: 'cancelRequested'),
        sessionId: any(named: 'sessionId'),
      ),
    ).thenAnswer((invocation) async {
      pendingCreation = (
        idempotencyKey: invocation.namedArguments[#idempotencyKey] as String,
        requestPayload: invocation.namedArguments[#requestPayload] as String,
        cancelRequested: invocation.namedArguments[#cancelRequested] as bool,
        sessionId: invocation.namedArguments[#sessionId] as String?,
      );
    });
    when(() => secureSessionService.requestPendingBidSessionCancellation())
        .thenAnswer((_) async {
          final current = pendingCreation;
          if (current != null) {
            pendingCreation = (
              idempotencyKey: current.idempotencyKey,
              requestPayload: current.requestPayload,
              cancelRequested: true,
              sessionId: current.sessionId,
            );
          }
        });
    when(() => secureSessionService.attachPendingBidSessionId(any()))
        .thenAnswer((invocation) async {
          final current = pendingCreation;
          if (current != null) {
            pendingCreation = (
              idempotencyKey: current.idempotencyKey,
              requestPayload: current.requestPayload,
              cancelRequested: current.cancelRequested,
              sessionId: invocation.positionalArguments.single as String,
            );
          }
        });
    when(() => secureSessionService.deletePendingBidSessionCreation())
        .thenAnswer((_) async {
          pendingCreation = null;
        });
    when(
      () => secureSessionService.savePendingBidSessionCancellationId(any()),
    ).thenAnswer((invocation) async {
      pendingCancellationId = invocation.positionalArguments.single as String;
    });
    when(() => secureSessionService.deletePendingBidSessionCancellationId())
        .thenAnswer((_) async {
          pendingCancellationId = null;
        });
    when(() => secureSessionService.saveActiveBidSessionId(any()))
        .thenAnswer((_) async {});
    when(() => secureSessionService.deleteActiveBidSessionId())
        .thenAnswer((_) async {});
    when(() => secureSessionService.saveActiveRideId(any()))
        .thenAnswer((_) async {});
    when(() => bookingRepository.cancelSession(any()))
        .thenAnswer((_) async => const Ok(null));
    when(() => bookingRepository.fetchOffers(any()))
        .thenAnswer((_) async => const Ok([]));
  });

  const testDriver = Driver(
    id: 'drv-01',
    name: 'Manong Driver',
    vehicleType: 'Sedan',
    plateNumber: 'ABC 1234',
    rating: 4.8,
    lat: 7.828,
    lng: 123.434,
    distanceKm: 0.8,
    etaMinutes: 3,
    score: 95,
  );

  const testTrip = BidSessionTrip(
    fare: 100,
    destination: Place(
      id: 'destination-1',
      name: 'Destination',
      fullAddress: 'Destination address',
      latitude: 7.83,
      longitude: 123.44,
    ),
    distance: '2 km',
    duration: '5 min',
  );

  group('BookingBloc — Initial State', () {
    test('starts as BookingInitial', () async {
      final bloc = _makeBookingBloc(
        driverRepo: driverRepo,
        bookingRepository: bookingRepository,
        driverProfileRepository: driverProfileRepository,
        secureSessionService: secureSessionService,
      );
      expect(bloc.state, isA<BookingInitial>());
      await bloc.close();
    });

    blocTest<BookingBloc, BookingState>(
      'clears a completed booking session so the next trip can start',
      build: () => _makeBookingBloc(
        driverRepo: driverRepo,
        bookingRepository: bookingRepository,
        driverProfileRepository: driverProfileRepository,
        secureSessionService: secureSessionService,
      ),
      act: (bloc) {
        bloc
          ..add(
            const DriverMatchedEvent(
              DriverMatchResult(
                driverId: 'drv-01',
                driverName: 'Manong Driver',
                vehicleType: 'Sedan',
                plateNumber: 'ABC 1234',
                proposedFare: 100,
              ),
            ),
          )
          ..add(const ResetBookingEvent());
      },
      expect: () => [isA<BookingDriverMatched>(), isA<BookingInitial>()],
      verify: (bloc) => expect(bloc.hasActiveBooking, isFalse),
    );
  });

  group('BookingBloc — RestoreActiveBookingEvent', () {
    test(
      'replays the saved create request with its original idempotency key',
      () async {
        const request = BookingSessionRequest(
          pickupLatitude: 7.828,
          pickupLongitude: 123.434,
          pickupName: 'Pickup address',
          dropoffLatitude: 7.83,
          dropoffLongitude: 123.44,
          dropoffName: 'Destination address',
          distanceKm: 2,
          durationMinutes: 5,
          customFareAmount: 10000,
          passengerNote: '',
        );
        pendingCreation = (
          idempotencyKey: 'saved-key-12345678',
          requestPayload: jsonEncode(request.toJson()),
          cancelRequested: false,
          sessionId: null,
        );
        when(() => bookingRepository.createSession(any())).thenAnswer(
          (_) async => const Ok(
            BidSessionSnapshot(
              id: 'restored-session',
              status: 'open',
              expiresAt: null,
              bookingReference: '701612345678901',
            ),
          ),
        );

        final bloc = _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
        );
        addTearDown(bloc.close);

        final restored = bloc.stream.firstWhere(
          (state) =>
              state is BookingSearching &&
              state.sessionId == 'restored-session',
        );
        bloc.add(const RestoreActiveBookingEvent());
        await restored.timeout(const Duration(milliseconds: 500));

        final replay =
            verify(() => bookingRepository.createSession(captureAny()))
                    .captured
                    .single
                as BookingSessionRequest;
        expect(replay.idempotencyKey, 'saved-key-12345678');
        expect(replay.toJson(), request.toJson());
        expect(bloc.activeBidSessionId, 'restored-session');
        expect(
          bloc.activeDriverSearch?.trip.destination.name,
          'Destination address',
        );
      },
    );
  });

  group('BookingBloc — ClearBookingForSignOutEvent', () {
    const request = BookingSessionRequest(
      pickupLatitude: 7.828,
      pickupLongitude: 123.434,
      pickupName: 'Pickup address',
      dropoffLatitude: 7.83,
      dropoffLongitude: 123.44,
      dropoffName: 'Destination address',
      distanceKm: 2,
      durationMinutes: 5,
      customFareAmount: 10000,
      passengerNote: '',
    );

    test(
      'drops an active search without cancelling it or writing storage',
      () async {
        pendingCreation = (
          idempotencyKey: 'saved-key-12345678',
          requestPayload: jsonEncode(request.toJson()),
          cancelRequested: false,
          sessionId: null,
        );
        when(() => bookingRepository.createSession(any())).thenAnswer(
          (_) async => const Ok(
            BidSessionSnapshot(
              id: 'passenger-a-session',
              status: 'open',
              expiresAt: null,
              bookingReference: '701612345678901',
            ),
          ),
        );
        final bloc = _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
        );
        addTearDown(bloc.close);
        final searching = bloc.stream.firstWhere(
          (state) => state is BookingSearching && state.sessionId != null,
        );
        bloc.add(const RestoreActiveBookingEvent());
        await searching.timeout(const Duration(milliseconds: 500));
        clearInteractions(secureSessionService);

        final cleared = bloc.stream.firstWhere(
          (state) => state is BookingInitial,
        );
        bloc.add(const ClearBookingForSignOutEvent());
        await cleared.timeout(const Duration(milliseconds: 500));

        expect(bloc.activeBidSessionId, isNull);
        expect(bloc.state.isBlockingBooking, isFalse);
        verifyNever(() => bookingRepository.cancelSession(any()));
        verifyNever(
          () => secureSessionService.savePendingBidSessionCancellationId(any()),
        );
        verifyNever(() => secureSessionService.saveActiveBidSessionId(any()));
      },
    );

    test('ignores a request that finishes after sign-out', () async {
      pendingCreation = (
        idempotencyKey: 'saved-key-12345678',
        requestPayload: jsonEncode(request.toJson()),
        cancelRequested: false,
        sessionId: null,
      );
      final created = Completer<Result<BidSessionSnapshot, Failure>>();
      when(() => bookingRepository.createSession(any()))
          .thenAnswer((_) => created.future);
      final bloc = _makeBookingBloc(
        driverRepo: driverRepo,
        bookingRepository: bookingRepository,
        driverProfileRepository: driverProfileRepository,
        secureSessionService: secureSessionService,
      );
      addTearDown(bloc.close);

      bloc.add(const RestoreActiveBookingEvent());
      await pumpEventQueue();
      bloc.add(const ClearBookingForSignOutEvent());
      await pumpEventQueue();
      created.complete(
        const Ok(
          BidSessionSnapshot(
            id: 'passenger-a-session',
            status: 'open',
            expiresAt: null,
            bookingReference: '701612345678901',
          ),
        ),
      );
      await pumpEventQueue();

      expect(bloc.state, isA<BookingInitial>());
      expect(bloc.activeBidSessionId, isNull);
      verifyNever(() => secureSessionService.saveActiveBidSessionId(any()));
      verifyNever(() => secureSessionService.attachPendingBidSessionId(any()));
    });
  });

  group('BookingBloc — LocateNearestDriverEvent', () {
    test(
      'retries empty discovery before showing the request action state',
      () async {
        var lookupCount = 0;
        when(
          () => driverRepo.getNearbyDrivers(
            lat: any(named: 'lat'),
            lng: any(named: 'lng'),
          ),
        ).thenAnswer((_) async {
          lookupCount++;
          return const Ok([]);
        });
        final bloc = _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
          nearestDriverMaxAttempts: 3,
          nearestDriverRetryDelay: Duration.zero,
        );

        final failure = bloc.stream.firstWhere(
          (state) => state is BookingFailure,
        );
        bloc.add(
          const LocateNearestDriverEvent(
            pickupLat: 7.828,
            pickupLng: 123.434,
            trip: testTrip,
          ),
        );

        final failureState = await failure as BookingFailure;
        expect(failureState.message, 'No drivers nearby');
        expect(failureState.isNoDriverFound, isTrue);
        expect(lookupCount, 3);
        verify(() => driverRepo.getNearbyDrivers(lat: 7.828, lng: 123.434))
            .called(3);

        await bloc.close();
      },
    );

    test('uses the bounded five-lookup production default', () async {
      var lookupCount = 0;
      when(
        () => driverRepo.getNearbyDrivers(
          lat: any(named: 'lat'),
          lng: any(named: 'lng'),
        ),
      ).thenAnswer((_) async {
        lookupCount++;
        return const Ok([]);
      });
      final bloc = BookingBloc(
        driverRepository: driverRepo,
        bookingRepository: bookingRepository,
        driverProfileRepository: driverProfileRepository,
        secureSessionService: secureSessionService,
        lifecycleCoordinator: AppLifecycleCoordinator(),
        nearestDriverRetryDelay: Duration.zero,
      );
      addTearDown(bloc.close);

      final failure = bloc.stream.firstWhere(
        (state) => state is BookingFailure,
      );
      bloc.add(
        const LocateNearestDriverEvent(
          pickupLat: 7.828,
          pickupLng: 123.434,
          trip: testTrip,
        ),
      );
      await failure.timeout(const Duration(milliseconds: 500));

      expect(lookupCount, 5);
    });

    test(
      'keeps the active trip available when the search leaves the page',
      () async {
        when(
          () => driverRepo.getNearbyDrivers(
            lat: any(named: 'lat'),
            lng: any(named: 'lng'),
          ),
        ).thenAnswer((_) async => const Ok([testDriver]));
        when(() => driverProfileRepository.fetchStats(any())).thenAnswer(
          (_) async => const Ok(DriverProfileStats(completedTrips: 42)),
        );
        when(() => driverProfileRepository.fetchReviews(any())).thenAnswer(
          (_) async => const Ok(
            OffsetPage<DriverReview>(
              items: [],
              hasMore: false,
              nextOffset: null,
            ),
          ),
        );
        final bloc = _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
          nearestDriverMaxAttempts: 1,
          nearestDriverRetryDelay: Duration.zero,
        );

        final finding = bloc.stream.firstWhere(
          (state) => state is FindingNearestDriver,
        );
        final nearest = bloc.stream.firstWhere(
          (state) => state is NearestDriverFound,
        );
        bloc.add(
          const LocateNearestDriverEvent(
            pickupLat: 7.828,
            pickupLng: 123.434,
            trip: testTrip,
          ),
        );
        await finding;

        expect(bloc.activeDriverSearch?.trip, testTrip);
        expect(bloc.activeDriverSearch?.pickupLat, 7.828);
        expect(bloc.activeDriverSearch?.pickupLng, 123.434);

        await nearest;
        await bloc.close();
      },
    );

    blocTest<BookingBloc, BookingState>(
      'emits [FindingNearestDriver, NearestDriverFound] when nearby drivers exist',
      build: () {
        when(
          () => driverRepo.getNearbyDrivers(
            lat: any(named: 'lat'),
            lng: any(named: 'lng'),
          ),
        ).thenAnswer((_) async => const Ok([testDriver]));

        when(() => driverProfileRepository.fetchStats(any())).thenAnswer(
          (_) async => const Ok(DriverProfileStats(completedTrips: 42)),
        );
        when(() => driverProfileRepository.fetchReviews(any())).thenAnswer(
          (_) async => const Ok(
            OffsetPage<DriverReview>(
              items: [],
              hasMore: false,
              nextOffset: null,
            ),
          ),
        );
        return _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
        );
      },
      act: (bloc) => bloc.add(
        const LocateNearestDriverEvent(
          pickupLat: 7.828,
          pickupLng: 123.434,
          trip: testTrip,
        ),
      ),
      expect: () => [
        isA<FindingNearestDriver>(),
        isA<NearestDriverFound>()
            .having((s) => s.driver.id, 'driver id', 'drv-01')
            .having((s) => s.isLoadingReviews, 'isLoadingReviews', true),
        isA<NearestDriverFound>()
            .having((s) => s.driver.id, 'driver id', 'drv-01')
            .having((s) => s.isLoadingReviews, 'isLoadingReviews', false),
      ],
    );

    blocTest<BookingBloc, BookingState>(
      'reports an availability outage instead of claiming no driver exists',
      build: () {
        when(
          () => driverRepo.getNearbyDrivers(
            lat: any(named: 'lat'),
            lng: any(named: 'lng'),
          ),
        ).thenAnswer(
          (_) async =>
              const Err(NetworkFailure('Unable to check nearby drivers.')),
        );
        return _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
          nearestDriverMaxAttempts: 5,
          nearestDriverRetryDelay: Duration.zero,
        );
      },
      act: (bloc) => bloc.add(
        const LocateNearestDriverEvent(
          pickupLat: 7.828,
          pickupLng: 123.434,
          trip: testTrip,
        ),
      ),
      expect: () => [
        isA<FindingNearestDriver>(),
        isA<BookingFailure>()
            .having(
              (state) => state.message,
              'message',
              'Check your internet and try again.',
            )
            .having(
              (state) => state.isNoDriverFound,
              'no-driver classification',
              isFalse,
            ),
      ],
      verify: (_) {
        verify(() => driverRepo.getNearbyDrivers(lat: 7.828, lng: 123.434))
            .called(1);
      },
    );

    blocTest<BookingBloc, BookingState>(
      'drops duplicate locate events while a search is active',
      build: () {
        when(
          () => driverRepo.getNearbyDrivers(
            lat: any(named: 'lat'),
            lng: any(named: 'lng'),
          ),
        ).thenAnswer((_) async => const Ok([testDriver]));
        when(() => driverProfileRepository.fetchStats(any())).thenAnswer(
          (_) async => const Ok(DriverProfileStats(completedTrips: 42)),
        );
        when(() => driverProfileRepository.fetchReviews(any())).thenAnswer(
          (_) async => const Ok(
            OffsetPage<DriverReview>(
              items: [],
              hasMore: false,
              nextOffset: null,
            ),
          ),
        );
        return _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
          nearestDriverMaxAttempts: 1,
          nearestDriverRetryDelay: Duration.zero,
        );
      },
      act: (bloc) {
        const event = LocateNearestDriverEvent(
          pickupLat: 7.828,
          pickupLng: 123.434,
          trip: testTrip,
        );
        bloc
          ..add(event)
          ..add(event);
      },
      expect: () => [
        isA<FindingNearestDriver>(),
        isA<NearestDriverFound>(),
        isA<NearestDriverFound>(),
      ],
      verify: (_) {
        verify(() => driverRepo.getNearbyDrivers(lat: 7.828, lng: 123.434))
            .called(1);
      },
    );
  });

  group('BookingBloc — booking request contract', () {
    const numericDriver = Driver(
      id: '42',
      name: 'Numeric Driver',
      vehicleType: 'Sedan',
      plateNumber: 'ABC 1234',
      rating: 4.8,
      lat: 7.828,
      lng: 123.434,
      distanceKm: 0.0,
      etaMinutes: 1,
      score: 0,
    );
    const selectedDriver = Driver(
      id: '77',
      name: 'Selected Driver',
      vehicleType: 'Sedan',
      plateNumber: 'XYZ 5678',
      rating: 4.9,
      lat: 7.829,
      lng: 123.435,
      distanceKm: 1.0,
      etaMinutes: 3,
      score: 1,
    );
    const pickupTrip = BidSessionTrip(
      fare: 100,
      destination: Place(
        id: 'destination-1',
        name: 'Destination',
        fullAddress: 'Destination address',
        latitude: 7.83,
        longitude: 123.44,
      ),
      distance: '2 km',
      duration: '5 min',
      pickupAddress: 'Pickup address',
    );

    blocTest<BookingBloc, BookingState>(
      'books the selected driver rather than the nearest driver',
      build: () {
        when(
          () => driverRepo.getNearbyDrivers(
            lat: any(named: 'lat'),
            lng: any(named: 'lng'),
          ),
        ).thenAnswer((_) async => const Ok([numericDriver, selectedDriver]));
        when(() => driverProfileRepository.fetchStats(any())).thenAnswer(
          (_) async => const Ok(DriverProfileStats(completedTrips: 1)),
        );
        when(() => driverProfileRepository.fetchReviews(any())).thenAnswer(
          (_) async => const Ok(
            OffsetPage<DriverReview>(
              items: [],
              hasMore: false,
              nextOffset: null,
            ),
          ),
        );
        when(() => bookingRepository.createSession(any())).thenAnswer(
          (_) async => const Ok(
            BidSessionSnapshot(
              id: '101',
              status: 'open',
              expiresAt: null,
              bookingReference: '701612345678901',
            ),
          ),
        );
        return _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
        );
      },
      act: (bloc) async {
        bloc.add(
          const LocateNearestDriverEvent(
            pickupLat: 7.828,
            pickupLng: 123.434,
            trip: pickupTrip,
          ),
        );
        await bloc.stream
            .where((state) => state is NearestDriverFound)
            .take(2)
            .toList();
        bloc.add(
          const StartDirectBookingEvent(
            targetDriver: selectedDriver,
            trip: pickupTrip,
            pickupLat: 7.828,
            pickupLng: 123.434,
            distanceKm: 2,
            durationMinutes: 5,
          ),
        );
      },
      expect: () => [
        isA<FindingNearestDriver>(),
        isA<NearestDriverFound>(),
        isA<NearestDriverFound>(),
        isA<BookingSearching>().having(
          (state) => state.isDirect,
          'direct booking',
          isTrue,
        ),
        isA<BookingSearching>()
            .having((state) => state.isDirect, 'direct booking', isTrue)
            .having((state) => state.sessionId, 'request ID', isNotNull),
        isA<BookingOffersReceived>()
            .having((state) => state.isDirect, 'direct booking', isTrue)
            .having((state) => state.offers, 'offers', isEmpty),
      ],
      verify: (_) {
        final request =
            verify(() => bookingRepository.createSession(captureAny()))
                    .captured
                    .single
                as BookingSessionRequest;
        expect(request.targetDriverId, 77);
      },
    );

    blocTest<BookingBloc, BookingState>(
      'shows the booking pause instead of retrying',
      build: () {
        when(() => bookingRepository.createSession(any())).thenAnswer(
          (_) async => const Err(
            BookingPausedFailure(
              'Booking is paused after several cancellations. '
              'Try again in 25 minutes.',
            ),
          ),
        );
        return _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
        );
      },
      act: (bloc) => bloc.add(
        const StartOpenBookingEvent(
          trip: pickupTrip,
          pickupLat: 7.828,
          pickupLng: 123.434,
          distanceKm: 2,
          durationMinutes: 5,
        ),
      ),
      expect: () => [
        isA<BookingSearching>(),
        isA<BookingFailure>().having(
          (state) => state.message,
          'message',
          'Booking is paused after several cancellations. '
              'Try again in 25 minutes.',
        ),
      ],
      verify: (_) {
        verify(() => secureSessionService.deletePendingBidSessionCreation())
            .called(greaterThanOrEqualTo(1));
      },
    );

    const groupTrip = BidSessionTrip(
      fare: 90,
      destination: Place(
        id: 'dropoff',
        name: 'Vista Slope',
        fullAddress: 'Vista Slope',
        latitude: 7.85,
        longitude: 123.45,
      ),
      distance: '2 km',
      duration: '5 min',
      pickupAddress: 'Mountain View',
      passengerCount: 3,
    );

    Driver driverCarrying(int people) => Driver(
      id: '77',
      name: 'Tricycle driver',
      vehicleType: 'Tricycle',
      plateNumber: 'ABC 123',
      rating: 4.8,
      lat: 7.829,
      lng: 123.435,
      distanceKm: 0.3,
      etaMinutes: 2,
      score: 1,
      onboardPassengerCount: people,
    );

    StartDirectBookingEvent bookGroupWith(Driver driver) =>
        StartDirectBookingEvent(
          targetDriver: driver,
          trip: groupTrip,
          pickupLat: 7.828,
          pickupLng: 123.434,
          distanceKm: 2,
          durationMinutes: 5,
        );

    final returnsToDriverList = isA<BookingFailure>()
        .having((state) => state.isDriverDeclined, 'choose again', isTrue)
        .having(
          (state) => state.message,
          'message',
          'Not enough seats left. Choose another driver.',
        );

    blocTest<BookingBloc, BookingState>(
      'does not send a group of three to a driver already carrying four',
      build: () => _makeBookingBloc(
        driverRepo: driverRepo,
        bookingRepository: bookingRepository,
        driverProfileRepository: driverProfileRepository,
        secureSessionService: secureSessionService,
      ),
      act: (bloc) => bloc.add(bookGroupWith(driverCarrying(4))),
      expect: () => [returnsToDriverList],
      verify: (_) => verifyNever(() => bookingRepository.createSession(any())),
    );

    blocTest<BookingBloc, BookingState>(
      'returns to the driver list when the driver fills up while sending',
      build: () {
        when(() => bookingRepository.createSession(any()))
            .thenAnswer((_) async => const Err(NotEnoughSeatsFailure()));
        return _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
        );
      },
      act: (bloc) => bloc.add(bookGroupWith(driverCarrying(2))),
      expect: () => [isA<BookingSearching>(), returnsToDriverList],
      verify: (_) {
        final request =
            verify(() => bookingRepository.createSession(captureAny()))
                    .captured
                    .single
                as BookingSessionRequest;
        expect(request.passengerCount, 3);
        verify(() => secureSessionService.deletePendingBidSessionCreation())
            .called(greaterThanOrEqualTo(1));
      },
    );

    blocTest<BookingBloc, BookingState>(
      'accepts a numeric session ID returned by the server',
      build: () {
        when(() => bookingRepository.createSession(any())).thenAnswer(
          (_) async => const Ok(
            BidSessionSnapshot(
              id: '202',
              status: 'open',
              expiresAt: null,
              bookingReference: '701612345678901',
            ),
          ),
        );
        return _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
        );
      },
      act: (bloc) => bloc.add(
        const StartOpenBookingEvent(
          trip: pickupTrip,
          pickupLat: 7.828,
          pickupLng: 123.434,
          distanceKm: 2,
          durationMinutes: 5,
        ),
      ),
      expect: () => [
        isA<BookingSearching>().having(
          (state) => state.isDirect,
          'open booking',
          isFalse,
        ),
        isA<BookingSearching>()
            .having((state) => state.isDirect, 'open booking', isFalse)
            .having((state) => state.sessionId, 'request ID', '202')
            .having(
              (state) => state.bookingReference,
              'public booking number',
              '701612345678901',
            ),
        isA<BookingOffersReceived>()
            .having((state) => state.isDirect, 'open booking', isFalse)
            .having((state) => state.offers, 'offers', isEmpty),
      ],
    );

    test(
      'persists an open booking before listening for driver offers',
      () async {
        when(() => bookingRepository.createSession(any())).thenAnswer(
          (_) async => const Ok(
            BidSessionSnapshot(
              id: 'cash-booking',
              status: 'open',
              expiresAt: null,
              bookingReference: '701612345678901',
            ),
          ),
        );
        final bloc = _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
        );
        addTearDown(bloc.close);
        final created = bloc.stream.firstWhere(
          (state) =>
              state is BookingSearching && state.sessionId == 'cash-booking',
        );
        bloc.add(
          const StartOpenBookingEvent(
            trip: testTrip,
            pickupLat: 7.82,
            pickupLng: 123.43,
            distanceKm: 2,
            durationMinutes: 5,
          ),
        );
        await created.timeout(const Duration(seconds: 1));
        verifyInOrder([
          () => bookingRepository.createSession(any()),
          () => secureSessionService.saveActiveBidSessionId('cash-booking'),
        ]);
        verifyNever(
          () => driverRepo.getNearbyDrivers(
            lat: any(named: 'lat'),
            lng: any(named: 'lng'),
          ),
        );
        expect(bloc.activeBidSessionId, 'cash-booking');
      },
    );

    test(
      'a selected driver decline clears the request and allows another choice',
      () async {
        when(() => bookingRepository.createSession(any())).thenAnswer(
          (_) async => const Ok(
            BidSessionSnapshot(
              id: 'selected-request',
              status: 'open',
              expiresAt: null,
            ),
          ),
        );
        final bloc = _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
        );
        addTearDown(bloc.close);
        Future<void> selectDriver() async {
          final waiting = bloc.stream.firstWhere(
            (state) => state is BookingOffersReceived,
          );
          bloc.add(
            const StartDirectBookingEvent(
              targetDriver: selectedDriver,
              trip: pickupTrip,
              pickupLat: 7.828,
              pickupLng: 123.434,
              distanceKm: 2,
              durationMinutes: 5,
            ),
          );
          await waiting.timeout(const Duration(seconds: 1));
        }

        await selectDriver();
        final declined = bloc.stream.firstWhere(
          (state) => state is BookingFailure && state.isDriverDeclined,
        );
        bloc.add(
          const UpdateOffersEvent(
            [],
            session: BidSessionSnapshot(
              id: 'selected-request',
              status: 'declined',
              expiresAt: null,
            ),
          ),
        );
        final result = await declined.timeout(
          const Duration(seconds: 1),
        ) as BookingFailure;
        expect(result.message, contains('Selected Driver declined'));
        expect(bloc.activeBidSessionId, isNull);
        expect(pendingCreation, isNull);
        verifyNever(() => bookingRepository.cancelSession(any()));
        await selectDriver();
        verify(() => bookingRepository.createSession(any())).called(2);
      },
    );

    test('a live update during a refresh is checked after it', () async {
      const open = BidSessionSnapshot(
        id: 'selected-request',
        status: 'open',
        expiresAt: null,
      );
      const declined = BidSessionSnapshot(
        id: 'selected-request',
        status: 'declined',
        expiresAt: null,
      );
      when(() => bookingRepository.createSession(any()))
          .thenAnswer((_) async => const Ok(open));
      final firstRefresh = Completer<Result<BidSessionSnapshot, Failure>>();
      var refreshes = 0;
      when(() => bookingRepository.fetchSession('selected-request')).thenAnswer(
        (_) => refreshes++ == 0
            ? firstRefresh.future
            : Future.value(const Ok(declined)),
      );
      final socket = _LiveSocket();
      final realtime = RealtimeWebSocketClient(
        uri: Uri.parse('ws://localhost/realtime'),
        tokenProvider: () async => 'token',
        connector: socket,
      );
      await realtime.start();
      final bloc = _makeBookingBloc(
        driverRepo: driverRepo,
        bookingRepository: bookingRepository,
        driverProfileRepository: driverProfileRepository,
        secureSessionService: secureSessionService,
        realtimeClient: realtime,
      );
      addTearDown(() async {
        await bloc.close();
        await realtime.dispose();
      });
      bloc.add(
        const StartDirectBookingEvent(
          targetDriver: selectedDriver,
          trip: pickupTrip,
          pickupLat: 7.828,
          pickupLng: 123.434,
          distanceKm: 2,
          durationMinutes: 5,
        ),
      );
      await pumpEventQueue();
      expect(refreshes, 1);

      final failure = bloc.stream.firstWhere(
        (state) => state is BookingFailure && state.isDriverDeclined,
      );
      socket.send({
        'id': 'event-1',
        'type': 'ride.offer.updated',
        'version': 1,
        'occurred_at': '2026-12-23T12:00:00Z',
        'scope': {'passenger_id': '7'},
        'payload': {
          'session': {'id': 'selected-request', 'status': 'declined'},
        },
      });
      await pumpEventQueue();
      firstRefresh.complete(const Ok(open));

      await failure.timeout(const Duration(seconds: 1));
      expect(refreshes, 2);
    });

    test('cancels the persisted booking ID when dispatch expires', () async {
      when(() => bookingRepository.createSession(any())).thenAnswer(
        (_) async => const Ok(
          BidSessionSnapshot(
            id: 'expired-cash-booking',
            status: 'open',
            expiresAt: null,
            bookingReference: '701612345678901',
          ),
        ),
      );
      final bloc = _makeBookingBloc(
        driverRepo: driverRepo,
        bookingRepository: bookingRepository,
        driverProfileRepository: driverProfileRepository,
        secureSessionService: secureSessionService,
      );
      addTearDown(bloc.close);
      final created = bloc.stream.firstWhere(
        (state) => state is BookingOffersReceived,
      );
      bloc.add(
        const StartOpenBookingEvent(
          trip: testTrip,
          pickupLat: 7.82,
          pickupLng: 123.43,
          distanceKm: 2,
          durationMinutes: 5,
        ),
      );
      await created.timeout(const Duration(seconds: 1));
      final expired = bloc.stream.firstWhere(
        (state) => state is BookingFailure && state.isRequestExpired,
      );
      bloc.add(
        UpdateOffersEvent(
          const [],
          session: BidSessionSnapshot(
            id: 'expired-cash-booking',
            status: 'expired',
            expiresAt: DateTime.now().subtract(const Duration(seconds: 1)),
          ),
        ),
      );
      await expired.timeout(const Duration(seconds: 1));
      verify(() => bookingRepository.cancelSession('expired-cash-booking'))
          .called(1);
      expect(bloc.activeBidSessionId, isNull);
      expect(pendingCancellationId, isNull);
      expect(bloc.hasActiveBooking, isFalse);
      expect(bloc.hasActiveDriverSearch, isFalse);
      expect(bloc.retryableDriverSearch?.trip.destination.name, 'Destination');
      expect(bloc.retryableDriverSearch?.trip.fare, 100);
      expect(bloc.retryableDriverSearch?.distanceKm, 2);
      expect(bloc.retryableDriverSearch?.durationMinutes, 5);
    });

    test('clears active session and allows reset when expired session remote cancellation fails', () async {
      var isExpired = false;
      when(() => bookingRepository.createSession(any())).thenAnswer(
        (_) async => const Ok(
          BidSessionSnapshot(
            id: 'expired-session-fail',
            status: 'open',
            expiresAt: null,
            bookingReference: '701612345678999',
          ),
        ),
      );
      when(() => bookingRepository.cancelSession('expired-session-fail'))
          .thenAnswer((_) async => const Err(ServerFailure('offline')));
      when(() => bookingRepository.fetchSession('expired-session-fail'))
          .thenAnswer(
            (_) async => Ok(
              BidSessionSnapshot(
                id: 'expired-session-fail',
                status: isExpired ? 'expired' : 'open',
                expiresAt: isExpired
                    ? DateTime.now().subtract(const Duration(seconds: 1))
                    : null,
              ),
            ),
          );
      final bloc = _makeBookingBloc(
        driverRepo: driverRepo,
        bookingRepository: bookingRepository,
        driverProfileRepository: driverProfileRepository,
        secureSessionService: secureSessionService,
      );
      addTearDown(bloc.close);
      final created = bloc.stream.firstWhere(
        (state) => state is BookingOffersReceived,
      );
      bloc.add(
        const StartOpenBookingEvent(
          trip: testTrip,
          pickupLat: 7.82,
          pickupLng: 123.43,
          distanceKm: 2,
          durationMinutes: 5,
        ),
      );
      await created.timeout(const Duration(seconds: 1));
      isExpired = true;
      final expired = bloc.stream.firstWhere(
        (state) => state is BookingFailure && state.isRequestExpired,
      );
      bloc.add(
        UpdateOffersEvent(
          const [],
          session: BidSessionSnapshot(
            id: 'expired-session-fail',
            status: 'expired',
            expiresAt: DateTime.now().subtract(const Duration(seconds: 1)),
          ),
        ),
      );
      await expired.timeout(const Duration(seconds: 1));
      expect(bloc.activeBidSessionId, isNull);

      final resetState = bloc.stream.firstWhere(
        (state) => state is BookingInitial,
      );
      bloc.add(const ResetBookingEvent());
      await resetState.timeout(const Duration(seconds: 1));
      expect(bloc.state, isA<BookingInitial>());
      expect(bloc.retryableDriverSearch, isNull);
    });

    test(
      'matches a direct booking from snapshot polling when realtime is absent',
      () async {
        var fetchCount = 0;
        when(() => bookingRepository.createSession(any())).thenAnswer(
          (_) async => const Ok(
            BidSessionSnapshot(
              id: '26',
              status: 'open',
              expiresAt: null,
              bookingReference: '701612345678901',
            ),
          ),
        );
        when(() => bookingRepository.fetchOffers('26')).thenAnswer((_) async {
          fetchCount++;
          if (fetchCount == 1) return const Ok([]);
          return const Ok([
            BookingOffer(
              offerId: '25',
              sessionId: '26',
              driverId: '2',
              driverName: '',
              vehicleType: '',
              plateNumber: '',
              status: 'pending',
              proposedFareAmount: 2970,
            ),
          ]);
        });
        when(
          () => bookingRepository.acceptOffer(sessionId: '26', offerId: '25'),
        ).thenAnswer(
          (_) async =>
              const Ok(AcceptedBooking(rideId: '24', fareAmount: 2970)),
        );
        when(() => secureSessionService.saveActiveRideId('24'))
            .thenAnswer((_) async {});

        final bloc = _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
          offerRefreshInterval: const Duration(milliseconds: 5),
        );
        final matched = bloc.stream.firstWhere(
          (state) => state is BookingDriverMatched,
        );

        bloc.add(
          const StartDirectBookingEvent(
            targetDriver: Driver(
              id: '2',
              name: 'Target Driver',
              vehicleType: 'Sedan',
              plateNumber: 'ABC 1234',
              rating: 4.8,
              lat: 7.828,
              lng: 123.434,
              distanceKm: 0.8,
              etaMinutes: 3,
              score: 95,
            ),
            trip: pickupTrip,
            pickupLat: 7.828,
            pickupLng: 123.434,
            distanceKm: 2,
            durationMinutes: 5,
          ),
        );

        final state = await matched.timeout(
          const Duration(milliseconds: 500),
        ) as BookingDriverMatched;
        expect(state.matchResult.driverName, 'Target Driver');
        expect(state.matchResult.vehicleType, 'Sedan');
        expect(state.matchResult.plateNumber, 'ABC 1234');
        expect(state.rideId, '24');
        expect(state.matchResult.proposedFare, 29.7);
        expect(fetchCount, greaterThanOrEqualTo(2));
        final fetchCountAtMatch = fetchCount;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(fetchCount, fetchCountAtMatch);
        verify(
          () => bookingRepository.acceptOffer(sessionId: '26', offerId: '25'),
        ).called(1);

        await bloc.close();
      },
    );
  });

  group('BookingBloc — rejected offer acceptance', () {
    test('keeps the other offers when the chosen one is gone', () async {
      const keptOffer = BookingOffer(
        offerId: '31',
        sessionId: '30',
        driverId: '4',
        driverName: 'Kept Driver',
        vehicleType: 'Sedan',
        plateNumber: 'KEP 1',
        status: 'pending',
        proposedFareAmount: 3000,
      );
      when(() => bookingRepository.createSession(any())).thenAnswer(
        (_) async => const Ok(
          BidSessionSnapshot(
            id: '30',
            status: 'open',
            expiresAt: null,
            bookingReference: '701612345678930',
          ),
        ),
      );
      when(() => bookingRepository.fetchOffers('30')).thenAnswer(
        (_) async => const Ok([
          BookingOffer(
            offerId: '32',
            sessionId: '30',
            driverId: '5',
            driverName: 'Gone Driver',
            vehicleType: 'Sedan',
            plateNumber: 'GON 2',
            status: 'pending',
            proposedFareAmount: 2800,
          ),
          keptOffer,
        ]),
      );
      when(
        () => bookingRepository.acceptOffer(sessionId: '30', offerId: '32'),
      ).thenAnswer(
        (_) async =>
            const Err(ServerFailure.withStatusCode('Offer not found.', 404)),
      );

      final bloc = _makeBookingBloc(
        driverRepo: driverRepo,
        bookingRepository: bookingRepository,
        driverProfileRepository: driverProfileRepository,
        secureSessionService: secureSessionService,
        offerRefreshInterval: const Duration(minutes: 5),
      );
      addTearDown(bloc.close);
      final offered = bloc.stream.firstWhere(
        (state) => state is BookingOffersReceived && state.offers.length == 2,
      );
      bloc.add(
        const StartOpenBookingEvent(
          trip: testTrip,
          pickupLat: 7.828,
          pickupLng: 123.434,
          distanceKm: 2,
          durationMinutes: 5,
        ),
      );
      await offered.timeout(const Duration(seconds: 1));

      final afterRejection = bloc.stream.firstWhere(
        (state) => state is! BookingOffersReceived || state.offers.length == 1,
      );
      bloc.add(
        const AcceptBidOfferEvent(
          offerId: '32',
          driverId: '5',
          driverName: 'Gone Driver',
          vehicleType: 'Sedan',
          plateNumber: 'GON 2',
          proposedFare: 28,
        ),
      );
      final state = await afterRejection.timeout(const Duration(seconds: 1));

      expect(state, isA<BookingOffersReceived>());
      final offers = state as BookingOffersReceived;
      expect(offers.offers, [keptOffer]);
      expect(offers.refreshError, 'That offer is no longer available.');
    });
  });

  group('BookingBloc — CancelBookingEvent', () {
    test(
      'stops offer polling after the booking session is cancelled',
      () async {
        final lifecycleCoordinator = AppLifecycleCoordinator();
        var fetchCount = 0;
        when(() => bookingRepository.createSession(any())).thenAnswer(
          (_) async => const Ok(
            BidSessionSnapshot(
              id: 'cancel-session',
              status: 'open',
              expiresAt: null,
              bookingReference: '701612345678901',
            ),
          ),
        );
        when(() => bookingRepository.fetchOffers('cancel-session'))
            .thenAnswer((_) async {
              fetchCount++;
              return const Ok([]);
            });
        final bloc = _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
          lifecycleCoordinator: lifecycleCoordinator,
          offerRefreshInterval: const Duration(milliseconds: 5),
        );
        var blocClosed = false;
        addTearDown(() async {
          if (!blocClosed) await bloc.close();
          await lifecycleCoordinator.dispose();
        });

        final offersReceived = bloc.stream.firstWhere(
          (state) => state is BookingOffersReceived,
        );
        bloc.add(
          const StartOpenBookingEvent(
            trip: testTrip,
            pickupLat: 7.82,
            pickupLng: 123.43,
            distanceKm: 2,
            durationMinutes: 5,
          ),
        );
        await offersReceived.timeout(const Duration(milliseconds: 500));
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(fetchCount, greaterThan(1));

        final bookingCanceled = bloc.stream.firstWhere(
          (state) => state is BookingCanceled,
        );
        bloc.add(const CancelBookingEvent());
        await bookingCanceled.timeout(const Duration(milliseconds: 500));
        final fetchCountAtCancellation = fetchCount;
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(fetchCount, fetchCountAtCancellation);
        await bloc.close();
        blocClosed = true;
      },
    );

    test(
      'retries an ambiguous creation with the same request before cancelling',
      () async {
        var createCalls = 0;
        when(() => bookingRepository.createSession(any()))
            .thenAnswer((_) async {
              createCalls++;
              if (createCalls == 1) {
                return const Err(
                  ServerFailure('This is taking too long. Try again.'),
                );
              }
              return const Ok(
                BidSessionSnapshot(
                  id: 'created-after-retry',
                  status: 'open',
                  expiresAt: null,
                  bookingReference: '701612345678901',
                ),
              );
            });
        when(() => bookingRepository.cancelSession('created-after-retry'))
            .thenAnswer((_) async => const Ok(null));
        final bloc = _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
        );

        final initialFailure = bloc.stream.firstWhere(
          (state) => state is BookingSessionRecoveryFailure,
        );
        bloc.add(
          const StartOpenBookingEvent(
            trip: testTrip,
            pickupLat: 7.82,
            pickupLng: 123.43,
            distanceKm: 2,
            durationMinutes: 5,
          ),
        );
        await initialFailure;

        final canceledState = bloc.stream.firstWhere(
          (state) => state is BookingCanceled,
        );
        bloc.add(const CancelBookingEvent());
        await canceledState;

        final captured = verify(
          () => bookingRepository.createSession(captureAny()),
        ).captured.cast<BookingSessionRequest>();
        expect(captured, hasLength(2));
        expect(captured[0].idempotencyKey, isNotEmpty);
        expect(captured[1].idempotencyKey, captured[0].idempotencyKey);
        expect(captured[1].toJson(), captured[0].toJson());
        expect(pendingCreation, isNull);
        expect(pendingCancellationId, isNull);

        await bloc.close();
      },
    );

    blocTest<BookingBloc, BookingState>(
      'emits BookingCanceled upon cancellation',
      build: () {
        return _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
        );
      },
      act: (bloc) => bloc.add(const CancelBookingEvent()),
      expect: () => [isA<BookingCanceled>()],
    );

    blocTest<BookingBloc, BookingState>(
      'emits BookingCanceled when no active session exists',
      build: () {
        return _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
        );
      },
      act: (bloc) => bloc.add(const CancelBookingEvent()),
      expect: () => [isA<BookingCanceled>()],
    );

    test('emits BookingCanceled and clears active session when remote cancellation succeeds', () async {
      when(() => bookingRepository.createSession(any())).thenAnswer(
        (_) async => const Ok(
          BidSessionSnapshot(
            id: 'cancel-session-1',
            status: 'open',
            expiresAt: null,
            bookingReference: '701612345678901',
          ),
        ),
      );
      when(() => bookingRepository.fetchOffers('cancel-session-1'))
          .thenAnswer((_) async => const Ok([]));
      when(() => bookingRepository.cancelSession('cancel-session-1'))
          .thenAnswer((_) async => const Ok(null));

      final bloc = _makeBookingBloc(
        driverRepo: driverRepo,
        bookingRepository: bookingRepository,
        driverProfileRepository: driverProfileRepository,
        secureSessionService: secureSessionService,
      );
      addTearDown(bloc.close);

      final offersReceived = bloc.stream.firstWhere(
        (state) => state is BookingOffersReceived,
      );
      bloc.add(
        const StartOpenBookingEvent(
          trip: testTrip,
          pickupLat: 7.82,
          pickupLng: 123.43,
          distanceKm: 2,
          durationMinutes: 5,
        ),
      );
      await offersReceived.timeout(const Duration(milliseconds: 500));
      expect(bloc.activeBidSessionId, 'cancel-session-1');

      final bookingCanceled = bloc.stream.firstWhere(
        (state) => state is BookingCanceled,
      );
      bloc.add(const CancelBookingEvent());
      await bookingCanceled.timeout(const Duration(milliseconds: 500));

      expect(bloc.activeBidSessionId, isNull);
      verify(() => secureSessionService.deleteActiveBidSessionId()).called(1);
    });

    test('emits BookingFailure and retains active session when remote cancellation fails', () async {
      when(() => bookingRepository.createSession(any())).thenAnswer(
        (_) async => const Ok(
          BidSessionSnapshot(
            id: 'cancel-session-2',
            status: 'open',
            expiresAt: null,
            bookingReference: '701612345678901',
          ),
        ),
      );
      when(() => bookingRepository.fetchOffers('cancel-session-2'))
          .thenAnswer((_) async => const Ok([]));
      when(() => bookingRepository.cancelSession('cancel-session-2'))
          .thenAnswer((_) async => const Err(ServerFailure('offline')));
      when(() => bookingRepository.fetchSession('cancel-session-2')).thenAnswer(
        (_) async => const Ok(
          BidSessionSnapshot(
            id: 'cancel-session-2',
            status: 'open',
            expiresAt: null,
          ),
        ),
      );

      final bloc = _makeBookingBloc(
        driverRepo: driverRepo,
        bookingRepository: bookingRepository,
        driverProfileRepository: driverProfileRepository,
        secureSessionService: secureSessionService,
      );
      addTearDown(bloc.close);

      final offersReceived = bloc.stream.firstWhere(
        (state) => state is BookingOffersReceived,
      );
      bloc.add(
        const StartOpenBookingEvent(
          trip: testTrip,
          pickupLat: 7.82,
          pickupLng: 123.43,
          distanceKm: 2,
          durationMinutes: 5,
        ),
      );
      await offersReceived.timeout(const Duration(milliseconds: 500));
      expect(bloc.activeBidSessionId, 'cancel-session-2');

      final failureState = bloc.stream.firstWhere(
        (state) => state is BookingSessionRecoveryFailure,
      );
      bloc.add(const CancelBookingEvent());
      final state = await failureState.timeout(
        const Duration(milliseconds: 500),
      );

      expect(state, isA<BookingSessionRecoveryFailure>());
      expect(
        (state as BookingSessionRecoveryFailure).message,
        contains('offline'),
      );
      expect(bloc.activeBidSessionId, 'cancel-session-2');
      verifyNever(() => secureSessionService.deleteActiveBidSessionId());
    });

    test('emits BookingFailure and retains active session when cancellation times out', () async {
      when(() => bookingRepository.createSession(any())).thenAnswer(
        (_) async => const Ok(
          BidSessionSnapshot(
            id: 'cancel-session-3',
            status: 'open',
            expiresAt: null,
            bookingReference: '701612345678901',
          ),
        ),
      );
      when(() => bookingRepository.fetchOffers('cancel-session-3'))
          .thenAnswer((_) async => const Ok([]));
      when(() => bookingRepository.cancelSession('cancel-session-3'))
          .thenThrow(TimeoutException('request timed out'));
      when(() => bookingRepository.fetchSession('cancel-session-3')).thenAnswer(
        (_) async => const Ok(
          BidSessionSnapshot(
            id: 'cancel-session-3',
            status: 'open',
            expiresAt: null,
          ),
        ),
      );

      final bloc = _makeBookingBloc(
        driverRepo: driverRepo,
        bookingRepository: bookingRepository,
        driverProfileRepository: driverProfileRepository,
        secureSessionService: secureSessionService,
      );
      addTearDown(bloc.close);

      final offersReceived = bloc.stream.firstWhere(
        (state) => state is BookingOffersReceived,
      );
      bloc.add(
        const StartOpenBookingEvent(
          trip: testTrip,
          pickupLat: 7.82,
          pickupLng: 123.43,
          distanceKm: 2,
          durationMinutes: 5,
        ),
      );
      await offersReceived.timeout(const Duration(milliseconds: 500));
      expect(bloc.activeBidSessionId, 'cancel-session-3');

      final failureState = bloc.stream.firstWhere(
        (state) => state is BookingSessionRecoveryFailure,
      );
      bloc.add(const CancelBookingEvent());
      final state = await failureState.timeout(
        const Duration(milliseconds: 500),
      );

      expect(state, isA<BookingSessionRecoveryFailure>());
      expect(bloc.activeBidSessionId, 'cancel-session-3');
      verifyNever(() => secureSessionService.deleteActiveBidSessionId());
    });

    test(
      'cancels a session after the pending create request resolves',
      () async {
        final creation = Completer<Result<BidSessionSnapshot, Failure>>();
        when(() => bookingRepository.createSession(any()))
            .thenAnswer((_) => creation.future);
        when(() => bookingRepository.cancelSession('31'))
            .thenAnswer((_) async => const Ok(null));

        final bloc = _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
        );
        addTearDown(bloc.close);

        final searching = bloc.stream.firstWhere(
          (state) => state is BookingSearching,
        );
        bloc.add(
          const StartOpenBookingEvent(
            trip: testTrip,
            pickupLat: 7.82,
            pickupLng: 123.43,
            distanceKm: 2,
            durationMinutes: 5,
          ),
        );
        await searching;
        await Future<void>.delayed(const Duration(milliseconds: 20));

        final cancellationRequested = bloc.stream.firstWhere(
          (state) => state is BookingSessionRecoveryInProgress,
        );
        bloc.add(const CancelBookingEvent());
        await cancellationRequested.timeout(const Duration(milliseconds: 500));
        verifyNever(() => bookingRepository.cancelSession('31'));

        final canceled = bloc.stream.firstWhere(
          (state) => state is BookingCanceled,
        );
        creation.complete(
          const Ok(
            BidSessionSnapshot(
              id: '31',
              status: 'open',
              expiresAt: null,
              bookingReference: '701612345678901',
            ),
          ),
        );
        await canceled.timeout(const Duration(milliseconds: 500));

        verify(() => bookingRepository.cancelSession('31')).called(1);
        verifyNever(() => bookingRepository.fetchOffers('31'));
        expect(bloc.activeBidSessionId, isNull);
        expect(bloc.state, isA<BookingCanceled>());
      },
    );

    test(
      'recovers an accepted session when cancellation loses the race',
      () async {
        var sessionReads = 0;
        when(() => bookingRepository.createSession(any())).thenAnswer(
          (_) async => const Ok(
            BidSessionSnapshot(
              id: 'cancel-session-4',
              status: 'open',
              expiresAt: null,
              bookingReference: '701612345678901',
            ),
          ),
        );
        when(() => bookingRepository.fetchOffers('cancel-session-4'))
            .thenAnswer((_) async => const Ok([]));
        when(
          () => bookingRepository.cancelSession('cancel-session-4'),
        ).thenAnswer(
          (_) async =>
              const Err(ValidationFailure('The booking was already accepted.')),
        );
        when(() => bookingRepository.fetchSession('cancel-session-4'))
            .thenAnswer((_) async {
              sessionReads++;
              if (sessionReads == 1) {
                return const Ok(
                  BidSessionSnapshot(
                    id: 'cancel-session-4',
                    status: 'open',
                    expiresAt: null,
                  ),
                );
              }
              return const Ok(
                BidSessionSnapshot(
                  id: 'cancel-session-4',
                  status: 'accepted',
                  expiresAt: null,
                  rideId: 'ride-55',
                ),
              );
            });

        final bloc = _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
        );
        addTearDown(bloc.close);

        final offersReceived = bloc.stream.firstWhere(
          (state) => state is BookingOffersReceived,
        );
        bloc.add(
          const StartOpenBookingEvent(
            trip: testTrip,
            pickupLat: 7.82,
            pickupLng: 123.43,
            distanceKm: 2,
            durationMinutes: 5,
          ),
        );
        await offersReceived.timeout(const Duration(milliseconds: 500));
        expect(bloc.activeBidSessionId, 'cancel-session-4');

        final recoveredRide = bloc.stream.firstWhere(
          (state) => state is BookingRideRecovered,
        );
        bloc.add(const CancelBookingEvent());
        final state = await recoveredRide.timeout(
          const Duration(milliseconds: 500),
        );

        expect(state, isA<BookingRideRecovered>());
        expect(bloc.activeBidSessionId, isNull);
        expect((state as BookingRideRecovered).rideId, 'ride-55');
        verify(() => secureSessionService.saveActiveRideId('ride-55'))
            .called(1);
      },
    );

    test('keeps nearby driver search active and blocking until explicitly cancelled', () async {
      when(
        () => driverRepo.getNearbyDrivers(
          lat: any(named: 'lat'),
          lng: any(named: 'lng'),
        ),
      ).thenAnswer((_) async => const Ok([]));
      final bloc = _makeBookingBloc(
        driverRepo: driverRepo,
        bookingRepository: bookingRepository,
        driverProfileRepository: driverProfileRepository,
        secureSessionService: secureSessionService,
      );
      addTearDown(bloc.close);

      final searching = bloc.stream.firstWhere(
        (state) => state is BookingFindingNearbyDrivers,
      );
      bloc.add(
        const StartNearbyDriverSearchEvent(
          trip: testTrip,
          pickupLat: 7.82,
          pickupLng: 123.43,
          distanceKm: 2,
          durationMinutes: 5,
        ),
      );
      await searching.timeout(const Duration(seconds: 1));

      expect(bloc.state, isA<BookingFindingNearbyDrivers>());
      expect(bloc.hasActiveDriverSearch, isTrue);
      expect(bloc.state.isBlockingBooking, isTrue);
      expect(bloc.activeDriverSearch?.trip.destination.name, 'Destination');
      expect(bloc.activeDriverSearch?.distanceKm, 2);
      expect(bloc.activeDriverSearch?.durationMinutes, 5);

      final canceled = bloc.stream.firstWhere(
        (state) => state is BookingCanceled,
      );
      bloc.add(const CancelBookingEvent());
      await canceled.timeout(const Duration(seconds: 1));

      expect(bloc.hasActiveDriverSearch, isFalse);
      expect(bloc.state.isBlockingBooking, isFalse);
      expect(bloc.activeDriverSearch, isNull);
    });
  });

  group('BookingBloc — Nearby driver search 15s timeout', () {
    const nearDriver = Driver(
      id: '11',
      name: 'Kuya Ben',
      vehicleType: 'Tricycle',
      plateNumber: 'ABC 123',
      rating: 4.9,
      lat: 7.821,
      lng: 123.431,
      distanceKm: 0.3,
      etaMinutes: 2,
      score: 1,
    );
    const farDriver = Driver(
      id: '12',
      name: 'Kuya Dan',
      vehicleType: 'Tricycle',
      plateNumber: 'XYZ 456',
      rating: 4.7,
      lat: 7.825,
      lng: 123.435,
      distanceKm: 0.9,
      etaMinutes: 4,
      score: 2,
    );

    testWidgets(
      'declares no driver found after 15 seconds when nearby discovery stays empty',
      (tester) async {
        var lookupCount = 0;
        when(() => driverRepo.getNearbyDrivers(lat: 7.82, lng: 123.43))
            .thenAnswer((_) async {
              lookupCount++;
              return const Ok([]);
            });
        final lifecycle = AppLifecycleCoordinator();
        final bloc = _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
          lifecycleCoordinator: lifecycle,
        );

        bloc.add(
          const StartNearbyDriverSearchEvent(
            trip: testTrip,
            pickupLat: 7.82,
            pickupLng: 123.43,
            distanceKm: 2,
            durationMinutes: 5,
          ),
        );
        await tester.pump();
        expect(bloc.state, isA<BookingFindingNearbyDrivers>());
        expect((bloc.state as BookingFindingNearbyDrivers).hasLoaded, isTrue);
        expect(lookupCount, 1);

        await tester.pump(const Duration(seconds: 14));
        expect(bloc.state, isA<BookingFindingNearbyDrivers>());
        expect(bloc.hasActiveDriverSearch, isTrue);
        expect(lookupCount, 5);

        await tester.pump(const Duration(seconds: 1));
        expect(bloc.state, isA<BookingFailure>());
        final failure = bloc.state as BookingFailure;
        expect(failure.isNoDriverFound, isTrue);
        expect(failure.message, 'No drivers nearby');
        expect(bloc.hasActiveDriverSearch, isFalse);
        expect(bloc.state.isBlockingBooking, isFalse);
        expect(
          bloc.retryableDriverSearch?.trip.destination.name,
          'Destination',
        );
        expect(bloc.retryableDriverSearch?.distanceKm, 2);
        expect(bloc.retryableDriverSearch?.durationMinutes, 5);

        final countAtTimeout = lookupCount;
        await tester.pump(const Duration(seconds: 10));
        expect(lookupCount, countAtTimeout);

        unawaited(bloc.close());
        unawaited(lifecycle.dispose());
        await tester.pump();
      },
    );

    testWidgets(
      'cancels the 15s timeout when drivers appear and restarts it if they all go offline',
      (tester) async {
        final responses = <List<Driver>>[
          const [],
          const [farDriver, nearDriver, nearDriver],
          const [nearDriver],
          const [],
        ];
        var callIndex = 0;
        when(() => driverRepo.getNearbyDrivers(lat: 7.82, lng: 123.43))
            .thenAnswer((_) async {
              final result = callIndex < responses.length
                  ? responses[callIndex]
                  : const <Driver>[];
              callIndex++;
              return Ok(result);
            });
        final lifecycle = AppLifecycleCoordinator();
        final bloc = _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
          lifecycleCoordinator: lifecycle,
        );

        bloc.add(
          const StartNearbyDriverSearchEvent(
            trip: testTrip,
            pickupLat: 7.82,
            pickupLng: 123.43,
            distanceKm: 2,
            durationMinutes: 5,
          ),
        );
        await tester.pump();
        expect((bloc.state as BookingFindingNearbyDrivers).drivers, isEmpty);

        await tester.pump(const Duration(seconds: 3));
        expect(bloc.state, isA<BookingFindingNearbyDrivers>());
        expect((bloc.state as BookingFindingNearbyDrivers).drivers, [
          nearDriver,
          farDriver,
        ]);

        await tester.pump(const Duration(seconds: 10));
        expect(bloc.state, isA<BookingFindingNearbyDrivers>());
        expect((bloc.state as BookingFindingNearbyDrivers).drivers, [
          nearDriver,
        ]);

        await tester.pump(const Duration(seconds: 7));
        expect(bloc.state, isA<BookingFindingNearbyDrivers>());

        await tester.pump(const Duration(seconds: 3));
        expect((bloc.state as BookingFindingNearbyDrivers).drivers, isEmpty);

        await tester.pump(const Duration(seconds: 14));
        expect(bloc.state, isA<BookingFindingNearbyDrivers>());

        await tester.pump(const Duration(seconds: 1));
        expect(bloc.state, isA<BookingFailure>());
        expect((bloc.state as BookingFailure).isNoDriverFound, isTrue);

        unawaited(bloc.close());
        unawaited(lifecycle.dispose());
        await tester.pump();
      },
    );

    testWidgets(
      'does not falsely declare no driver found during an availability error',
      (tester) async {
        var shouldFail = true;
        when(() => driverRepo.getNearbyDrivers(lat: 7.82, lng: 123.43))
            .thenAnswer((_) async {
              if (shouldFail) {
                return const Err(NetworkFailure('Offline'));
              }
              return const Ok([]);
            });
        final lifecycle = AppLifecycleCoordinator();
        final bloc = _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
          lifecycleCoordinator: lifecycle,
        );

        bloc.add(
          const StartNearbyDriverSearchEvent(
            trip: testTrip,
            pickupLat: 7.82,
            pickupLng: 123.43,
            distanceKm: 2,
            durationMinutes: 5,
          ),
        );
        await tester.pump();
        expect(bloc.state, isA<BookingFindingNearbyDrivers>());
        expect(
          (bloc.state as BookingFindingNearbyDrivers).errorMessage,
          isNotNull,
        );

        await tester.pump(const Duration(seconds: 20));
        expect(bloc.state, isA<BookingFindingNearbyDrivers>());
        expect(
          (bloc.state as BookingFindingNearbyDrivers).errorMessage,
          isNotNull,
        );

        shouldFail = false;
        bloc.add(const RefreshBookingSessionEvent());
        await tester.pump();
        expect(
          (bloc.state as BookingFindingNearbyDrivers).errorMessage,
          isNull,
        );

        await tester.pump(const Duration(seconds: 14));
        expect(bloc.state, isA<BookingFindingNearbyDrivers>());

        await tester.pump(const Duration(seconds: 1));
        expect(bloc.state, isA<BookingFailure>());
        expect((bloc.state as BookingFailure).isNoDriverFound, isTrue);

        unawaited(bloc.close());
        unawaited(lifecycle.dispose());
        await tester.pump();
      },
    );

    testWidgets(
      'pauses the 15s countdown in background and finishes remaining time on resume',
      (tester) async {
        var currentTime = DateTime.utc(2026, 11, 25, 10, 0, 0);
        when(() => driverRepo.getNearbyDrivers(lat: 7.82, lng: 123.43))
            .thenAnswer((_) async => const Ok([]));
        final lifecycle = AppLifecycleCoordinator();
        final bloc = _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
          lifecycleCoordinator: lifecycle,
          now: () => currentTime,
        );

        bloc.add(
          const StartNearbyDriverSearchEvent(
            trip: testTrip,
            pickupLat: 7.82,
            pickupLng: 123.43,
            distanceKm: 2,
            durationMinutes: 5,
          ),
        );
        await tester.pump();

        currentTime = currentTime.add(const Duration(seconds: 5));
        await tester.pump(const Duration(seconds: 5));
        lifecycle.update(isForeground: false);
        await tester.pump(const Duration(seconds: 30));
        expect(bloc.state, isA<BookingFindingNearbyDrivers>());
        verify(
          () => driverRepo.continueSearchInBackground(lat: 7.82, lng: 123.43),
        ).called(1);
        verifyNever(() => driverRepo.stopBackgroundSearch());

        currentTime = currentTime.add(const Duration(seconds: 30));
        lifecycle.update(isForeground: true);
        await tester.pump();
        verify(() => driverRepo.stopBackgroundSearch()).called(1);
        await tester.pump(const Duration(seconds: 9));
        expect(bloc.state, isA<BookingFindingNearbyDrivers>());

        await tester.pump(const Duration(seconds: 1));
        expect(bloc.state, isA<BookingFailure>());
        expect((bloc.state as BookingFailure).isNoDriverFound, isTrue);

        unawaited(bloc.close());
        unawaited(lifecycle.dispose());
        await tester.pump();
      },
    );

    testWidgets(
      'reset followed immediately by StartNearbyDriverSearchEvent does not clobber the new search',
      (tester) async {
        when(() => driverRepo.getNearbyDrivers(lat: 7.82, lng: 123.43))
            .thenAnswer((_) async => const Ok([]));
        final lifecycle = AppLifecycleCoordinator();
        final bloc = _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
          lifecycleCoordinator: lifecycle,
        );

        bloc.add(const ResetBookingEvent());
        bloc.add(
          const StartNearbyDriverSearchEvent(
            trip: testTrip,
            pickupLat: 7.82,
            pickupLng: 123.43,
            distanceKm: 2,
            durationMinutes: 5,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(bloc.state, isA<BookingFindingNearbyDrivers>());
        expect(bloc.hasActiveDriverSearch, isTrue);

        unawaited(bloc.close());
        unawaited(lifecycle.dispose());
        await tester.pump();
      },
    );

    test(
      'preserves cancellation requested while pending creation is being saved',
      () async {
        final saveCompleter = Completer<void>();
        when(
          () => secureSessionService.savePendingBidSessionCreation(
            idempotencyKey: any(named: 'idempotencyKey'),
            requestPayload: any(named: 'requestPayload'),
            cancelRequested: any(named: 'cancelRequested'),
            sessionId: any(named: 'sessionId'),
          ),
        ).thenAnswer((invocation) async {
          await saveCompleter.future;
          pendingCreation = (
            idempotencyKey:
                invocation.namedArguments[#idempotencyKey] as String,
            requestPayload:
                invocation.namedArguments[#requestPayload] as String,
            cancelRequested:
                invocation.namedArguments[#cancelRequested] as bool,
            sessionId: invocation.namedArguments[#sessionId] as String?,
          );
        });
        when(() => bookingRepository.createSession(any())).thenAnswer(
          (_) async => const Ok(
            BidSessionSnapshot(
              id: 'cancel-during-save',
              status: 'open',
              expiresAt: null,
            ),
          ),
        );
        when(() => bookingRepository.cancelSession('cancel-during-save'))
            .thenAnswer((_) async => const Ok(null));

        final bloc = _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
        );
        addTearDown(bloc.close);

        bloc.add(
          const StartOpenBookingEvent(
            trip: testTrip,
            pickupLat: 7.82,
            pickupLng: 123.43,
            distanceKm: 2,
            durationMinutes: 5,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        final canceled = bloc.stream.firstWhere(
          (state) => state is BookingCanceled,
        );
        bloc.add(const CancelBookingEvent());
        await Future<void>.delayed(Duration.zero);
        saveCompleter.complete();
        await canceled.timeout(const Duration(seconds: 1));

        verify(() => bookingRepository.cancelSession('cancel-during-save'))
            .called(1);
        expect(bloc.state, isA<BookingCanceled>());
      },
    );

    testWidgets(
      'waits for an in-flight nearby lookup when the 15s timeout fires',
      (tester) async {
        var callCount = 0;
        final slowLookup = Completer<Result<List<Driver>, Failure>>();
        when(() => driverRepo.getNearbyDrivers(lat: 7.82, lng: 123.43))
            .thenAnswer((_) {
              callCount++;
              if (callCount < 5) {
                return Future.value(const Ok(<Driver>[]));
              }
              return slowLookup.future;
            });
        final lifecycle = AppLifecycleCoordinator();
        final bloc = _makeBookingBloc(
          driverRepo: driverRepo,
          bookingRepository: bookingRepository,
          driverProfileRepository: driverProfileRepository,
          secureSessionService: secureSessionService,
          lifecycleCoordinator: lifecycle,
        );

        bloc.add(
          const StartNearbyDriverSearchEvent(
            trip: testTrip,
            pickupLat: 7.82,
            pickupLng: 123.43,
            distanceKm: 2,
            durationMinutes: 5,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 15));
        expect(callCount, 5);
        expect(bloc.state, isA<BookingFindingNearbyDrivers>());

        slowLookup.complete(const Ok([nearDriver]));
        await tester.pump();

        expect(bloc.state, isA<BookingFindingNearbyDrivers>());
        expect((bloc.state as BookingFindingNearbyDrivers).drivers, [
          nearDriver,
        ]);

        unawaited(bloc.close());
        unawaited(lifecycle.dispose());
        await tester.pump();
      },
    );
  });
}
