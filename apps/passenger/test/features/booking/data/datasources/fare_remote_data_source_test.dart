import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/booking/data/datasources/fare_remote_data_source.dart';
import 'package:passenger/src/features/booking/domain/entities/fare_discount.dart';

class _MockDio extends Mock implements Dio {}

void main() {
  test('requests fare estimates from the canonical fares route', () async {
    final dio = _MockDio();
    final dataSource = FareRemoteDataSourceImpl(dio);
    when(
      () => dio.post<Map<String, dynamic>>(
        any(),
        data: any<dynamic>(named: 'data'),
      ),
    ).thenAnswer(
      (_) async => Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(path: '/api/v1/fares/estimate'),
        statusCode: 200,
        data: const <String, dynamic>{
          'base_fare': 50,
          'distance_charge': 15,
          'time_charge': 4,
          'surge_charge': 0,
          'total_fare': 69,
        },
      ),
    );

    final result = await dataSource.fetchEstimate(
      distanceKm: 3,
      durationMinutes: 12,
      originLatitude: 14.5,
      originLongitude: 121,
      destinationLatitude: 14.6,
      destinationLongitude: 121.1,
    );

    expect(result.totalFare, 69);
    verify(
      () => dio.post<Map<String, dynamic>>(
        '/api/v1/fares/estimate',
        data: <String, dynamic>{
          'distance_km': 3,
          'duration_minutes': 12,
          'origin_latitude': 14.5,
          'origin_longitude': 121,
          'destination_latitude': 14.6,
          'destination_longitude': 121.1,
        },
      ),
    ).called(1);
  });

  test('sends the declared fare discount and reads the adjustments', () async {
    final dio = _MockDio();
    final dataSource = FareRemoteDataSourceImpl(dio);
    when(
      () => dio.post<Map<String, dynamic>>(
        any(),
        data: any<dynamic>(named: 'data'),
      ),
    ).thenAnswer(
      (_) async => Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(path: '/api/v1/fares/estimate'),
        statusCode: 200,
        data: const <String, dynamic>{
          'base_fare': 20,
          'distance_charge': 15,
          'time_charge': 0,
          'surge_charge': 0,
          'airport_surcharge': 4,
          'fare_discount': 4,
          'total_fare': 35,
        },
      ),
    );

    final result = await dataSource.fetchEstimate(
      distanceKm: 5.3,
      durationMinutes: 12,
      originLatitude: 7.8256,
      originLongitude: 123.4596,
      destinationLatitude: 7.8257,
      destinationLongitude: 123.437,
      discount: FareDiscount.senior,
    );

    expect(result.totalFare, 35);
    expect(result.airportSurcharge, 4);
    expect(result.fareDiscount, 4);
    verify(
      () => dio.post<Map<String, dynamic>>(
        '/api/v1/fares/estimate',
        data: <String, dynamic>{
          'distance_km': 5.3,
          'duration_minutes': 12,
          'origin_latitude': 7.8256,
          'origin_longitude': 123.4596,
          'destination_latitude': 7.8257,
          'destination_longitude': 123.437,
          'fare_discount': 'senior',
        },
      ),
    ).called(1);
  });

  test('asks for the fare of the whole group', () async {
    final dio = _MockDio();
    final dataSource = FareRemoteDataSourceImpl(dio);
    when(
      () => dio.post<Map<String, dynamic>>(
        any(),
        data: any<dynamic>(named: 'data'),
      ),
    ).thenAnswer(
      (_) async => Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(path: '/api/v1/fares/estimate'),
        statusCode: 200,
        data: const <String, dynamic>{
          'base_fare': 60,
          'distance_charge': 45,
          'time_charge': 0,
          'surge_charge': 0,
          'total_fare': 105,
          'passenger_count': 3,
        },
      ),
    );

    final result = await dataSource.fetchEstimate(
      distanceKm: 5.3,
      durationMinutes: 12,
      originLatitude: 7.8256,
      originLongitude: 123.4596,
      destinationLatitude: 7.8257,
      destinationLongitude: 123.437,
      passengerCount: 3,
    );

    expect(result.passengerCount, 3);
    final sent = verify(
      () => dio.post<Map<String, dynamic>>(
        '/api/v1/fares/estimate',
        data: captureAny<dynamic>(named: 'data'),
      ),
    ).captured.single;
    expect(sent, containsPair('passenger_count', 3));
  });
}
