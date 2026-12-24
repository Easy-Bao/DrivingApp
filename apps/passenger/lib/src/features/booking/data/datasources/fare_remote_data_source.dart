import 'package:dio/dio.dart';
import 'package:passenger/src/features/booking/booking.dart';
import 'package:passenger/src/features/booking/data/dto/fare_estimate_dto.dart';

abstract class FareRemoteDataSource() {
  Future<FareEstimate> fetchEstimate({
    required double distanceKm,
    required double durationMinutes,
    required double originLatitude,
    required double originLongitude,
    required double destinationLatitude,
    required double destinationLongitude,
    FareDiscount discount = FareDiscount.none,
    int passengerCount = 1,
  });
}

class FareRemoteDataSourceImpl(this._dio) implements FareRemoteDataSource {
  final Dio _dio;

  @override
  Future<FareEstimate> fetchEstimate({
    required double distanceKm,
    required double durationMinutes,
    required double originLatitude,
    required double originLongitude,
    required double destinationLatitude,
    required double destinationLongitude,
    FareDiscount discount = FareDiscount.none,
    int passengerCount = 1,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/v1/fares/estimate',
      data: {
        'distance_km': distanceKm,
        'duration_minutes': durationMinutes,
        'origin_latitude': originLatitude,
        'origin_longitude': originLongitude,
        'destination_latitude': destinationLatitude,
        'destination_longitude': destinationLongitude,
        if (discount.applies) 'fare_discount': discount.wireValue,
        if (passengerCount > 1) 'passenger_count': passengerCount,
      },
    );
    return FareEstimateDto.fromJson(response.data ?? const <String, dynamic>{})
        .toDomain();
  }
}
