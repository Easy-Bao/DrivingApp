import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/booking/data/datasources/booking_remote_data_source.dart';
import 'package:passenger/src/features/booking/data/repositories/booking_repository_impl.dart';
import 'package:passenger/src/features/booking/domain/entities/bid_session_snapshot.dart';
import 'package:passenger/src/features/booking/domain/entities/booking_session_request.dart';
import 'package:passenger/src/features/booking/domain/failures/booking_failures.dart';
import 'package:passenger/src/features/booking/domain/repositories/booking_repository.dart';

class MockBookingRemoteDataSource extends Mock
    implements BookingRemoteDataSource {}

void main() {
  late MockBookingRemoteDataSource dataSource;
  late BookingRepositoryImpl repository;

  setUpAll(() => registerFallbackValue(<String, dynamic>{}));

  setUp(() {
    dataSource = MockBookingRemoteDataSource();
    repository = BookingRepositoryImpl(dataSource: dataSource);
  });

  test('serializes IDs and money using the server booking contract', () async {
    Map<String, dynamic>? sentBody;
    when(() => dataSource.createSession(any())).thenAnswer((invocation) async {
      sentBody = Map<String, dynamic>.from(
        invocation.positionalArguments.single as Map,
      );
      return <String, dynamic>{
        'id': 77,
        'booking_reference': '701612345678901',
        'status': 'open',
      };
    });

    final result = await repository.createSession(
      const BookingSessionRequest(
        pickupLatitude: 7.828,
        pickupLongitude: 123.434,
        pickupName: 'Mountain View',
        dropoffLatitude: 7.85,
        dropoffLongitude: 123.45,
        dropoffName: 'Vista Slope',
        distanceKm: 3.2,
        durationMinutes: 8,
        customFareAmount: 2764,
        passengerNote: 'Gate 2',
        targetDriverId: 42,
      ),
    );

    final created = result.fold(
      (failure) => throw StateError(failure.message),
      (value) => value,
    );
    expect(created.id, '77');
    expect(created.bookingReference, '701612345678901');
    expect(sentBody?['target_driver_id'], 42);
    expect(sentBody?['custom_fare'], 2764);
    expect(sentBody?['payment_method'], 'cash');
    expect(sentBody?['dropoff_latitude'], 7.85);
    expect(sentBody?['dropoff_longitude'], 123.45);
  });

  test('exposes legacy repository success through a strict result', () async {
    when(() => dataSource.createSession(any())).thenAnswer(
      (_) async => <String, dynamic>{
        'id': 77,
        'booking_reference': '701612345678901',
        'status': 'open',
      },
    );

    final BookingRepository contract = repository;
    final result = await contract.createSessionResult(
      const BookingSessionRequest(
        pickupLatitude: 7.828,
        pickupLongitude: 123.434,
        pickupName: 'Mountain View',
        dropoffLatitude: 7.85,
        dropoffLongitude: 123.45,
        dropoffName: 'Vista Slope',
        distanceKm: 3.2,
        durationMinutes: 8,
        customFareAmount: 2764,
        passengerNote: '',
      ),
    );

    expect(result, isA<Ok<BidSessionSnapshot, DomainFailure>>());
    expect(
      result.fold(
        (failure) => throw StateError(failure.message),
        (value) => value.id,
      ),
      '77',
    );
  });

  test(
    'keeps forbidden booking responses separate from session expiry',
    () async {
      final request = RequestOptions(path: '/api/v1/bids');
      when(() => dataSource.createSession(any())).thenThrow(
        DioException(
          requestOptions: request,
          response: Response<Object?>(requestOptions: request, statusCode: 403),
          type: DioExceptionType.badResponse,
        ),
      );

      final result = await repository.createSession(
        const BookingSessionRequest(
          pickupLatitude: 7.828,
          pickupLongitude: 123.434,
          pickupName: 'Mountain View',
          dropoffLatitude: 7.85,
          dropoffLongitude: 123.45,
          dropoffName: 'Vista Slope',
          distanceKm: 3.2,
          durationMinutes: 8,
          customFareAmount: 2764,
          passengerNote: '',
        ),
      );

      result.fold((failure) {
        expect(failure, isA<ServerFailure>());
        expect(failure, isNot(isA<AuthFailure>()));
        expect(failure.message, 'This is not available for your account.');
        expect((failure as ServerFailure).statusCode, 403);
      }, (_) => fail('Expected a permission failure.'));
    },
  );

  test('explains a booking pause after repeated cancellations', () async {
    final request = RequestOptions(path: '/api/v1/bids');
    when(() => dataSource.createSession(any())).thenThrow(
      DioException(
        requestOptions: request,
        response: Response<Object?>(
          requestOptions: request,
          statusCode: 403,
          data: <String, dynamic>{
            'code': 'booking_paused',
            'message':
                'Booking is paused after several cancellations. '
                'Try again in 25 minutes.',
          },
        ),
        type: DioExceptionType.badResponse,
      ),
    );

    final result = await repository.createSession(
      const BookingSessionRequest(
        pickupLatitude: 7.828,
        pickupLongitude: 123.434,
        pickupName: 'Mountain View',
        dropoffLatitude: 7.85,
        dropoffLongitude: 123.45,
        dropoffName: 'Vista Slope',
        distanceKm: 3.2,
        durationMinutes: 8,
        customFareAmount: 2764,
        passengerNote: '',
      ),
    );

    result.fold((failure) {
      expect(failure, isA<BookingPausedFailure>());
      expect(
        failure.message,
        'Booking is paused after several cancellations. '
        'Try again in 25 minutes.',
      );
    }, (_) => fail('Expected a booking pause.'));
  });

  test('normalizes numeric accepted ride IDs and minor-unit fare', () async {
    when(
      () => dataSource.acceptOffer(sessionId: 'session-1', offerId: 'offer-2'),
    ).thenAnswer(
      (_) async => <String, dynamic>{
        'ride_id': 901,
        'ride': <String, dynamic>{'fare_amount': '2764'},
      },
    );

    final result = await repository.acceptOffer(
      sessionId: 'session-1',
      offerId: 'offer-2',
    );

    expect(result.isOk, isTrue);
    final booking = result.getOrElse(
      (_) => throw StateError('Expected an accepted booking.'),
    );
    expect(booking.rideId, '901');
    expect(booking.fareAmount, 2764);
  });

  test(
    'keeps an actionable offer when optional driver display fields are blank',
    () async {
      when(() => dataSource.fetchOffers('26')).thenAnswer(
        (_) async => <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 25,
            'session_id': 26,
            'driver_id': 2,
            'driver_name': '',
            'vehicle_type': '',
            'plate_number': '',
            'proposed_fare': 2970,
            'status': 'pending',
          },
        ],
      );

      final result = await repository.fetchOffers('26');

      expect(result.isOk, isTrue);
      final offers = result.getOrElse(
        (_) => throw StateError('Expected the pending offer to be retained.'),
      );
      expect(offers, hasLength(1));
      expect(offers.single.offerId, '25');
      expect(offers.single.sessionId, '26');
      expect(offers.single.driverId, '2');
      expect(offers.single.proposedFareAmount, 2970);
    },
  );

  test('explains when the chosen driver has no room for the group', () async {
    final request = RequestOptions(path: '/api/v1/bids');
    when(() => dataSource.createSession(any())).thenThrow(
      DioException(
        requestOptions: request,
        response: Response<Object?>(
          requestOptions: request,
          statusCode: 409,
          data: <String, dynamic>{'code': 'not_enough_seats'},
        ),
        type: DioExceptionType.badResponse,
      ),
    );

    final result = await repository.createSession(
      const BookingSessionRequest(
        pickupLatitude: 7.828,
        pickupLongitude: 123.434,
        pickupName: 'Mountain View',
        dropoffLatitude: 7.85,
        dropoffLongitude: 123.45,
        dropoffName: 'Vista Slope',
        distanceKm: 3.2,
        durationMinutes: 8,
        customFareAmount: 8292,
        passengerNote: '',
        passengerCount: 3,
      ),
    );

    result.fold((failure) {
      expect(failure, isA<NotEnoughSeatsFailure>());
      expect(failure.message, 'Not enough seats left. Choose another driver.');
    }, (_) => fail('Expected a seat refusal.'));
  });
}
