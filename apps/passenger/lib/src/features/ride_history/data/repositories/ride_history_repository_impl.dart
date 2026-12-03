import 'dart:async';

import 'package:dio/dio.dart';
import 'package:foundation/foundation.dart';
import 'package:passenger/src/features/ride_history/data/datasources/ride_history_remote_data_source.dart';
import 'package:passenger/src/features/ride_history/domain/entities/ride_history_overview.dart';
import 'package:passenger/src/features/ride_history/domain/repositories/ride_history_repository.dart';
import 'package:passenger/src/features/ride_history/ride_history.dart';

const List<String> _monthAbbreviations = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _shortenAddress(String fullAddress) {
  final parts = fullAddress.split(',').map((part) => part.trim()).toList();
  if (parts.length >= 2) {
    return '${parts[parts.length - 2]}, ${parts.last}';
  }
  return fullAddress;
}

final class RideHistoryRepositoryImpl({required this._remoteDataSource})
    implements RideHistoryRepository {
  final RideHistoryRemoteDataSource _remoteDataSource;

  Failure _mapExceptionToFailure(Object error) {
    if (error is DioException) {
      final statusCode = error.response?.statusCode;
      if (statusCode == 401) {
        return const AuthFailure(
          'Your session has ended. Sign in again to view activity.',
        );
      }
      if (statusCode == 403) {
        return const ServerFailure.withStatusCode(
          'You do not have permission to view this activity.',
          403,
        );
      }
    }
    if (error is ServerException) {
      if (error.statusCode == 401) {
        return const AuthFailure(
          'Session expired or unauthorized. Please sign in again.',
        );
      }
      if (error.statusCode == 403) {
        return const ServerFailure.withStatusCode(
          'You do not have permission to view this activity.',
          403,
        );
      }
    }
    return FailureMapper.fromException(
      error,
      serverMessage: 'Unable to load activity. Try again.',
      cacheMessage: 'Unable to read saved activity data.',
    );
  }

  @override
  Future<Result<RideHistoryOverview, Failure>> fetchRideHistoryOverview(
    String passengerId, {
    int limit = 25,
  }) async {
    try {
      final pageFuture = _remoteDataSource.fetchRideHistory(
        passengerId,
        limit: limit,
        cursor: '',
      );
      final summaryFuture = _remoteDataSource.fetchSummary(passengerId);
      // Awaiting both together keeps a failure in either request handled.
      final (rawPage, summary) = await (pageFuture, summaryFuture).wait;
      return Ok(
        RideHistoryOverview(
          rides: _mapPage(rawPage),
          weeklyFareAmount: SafeParse.toInt(summary['this_week_fare_amount']),
          weeklyRideCount: SafeParse.toInt(
            summary['this_week_completed_rides'],
          ),
        ),
      );
    } on ParallelWaitError<Object?, (AsyncError?, AsyncError?)> catch (error) {
      final (pageError, summaryError) = error.errors;
      return Err(
        _mapExceptionToFailure(
          pageError?.error ?? summaryError?.error ?? error,
        ),
      );
    } catch (error) {
      return Err(_mapExceptionToFailure(error));
    }
  }

  @override
  Future<Result<OffsetPage<RideHistory>, Failure>> fetchRideHistory(
    String passengerId, {
    int limit = 25,
    int offset = 0,
    String? cursor,
    String? status,
    String? search,
  }) async {
    try {
      final rawPage = await _remoteDataSource.fetchRideHistory(
        passengerId,
        limit: limit,
        offset: offset,
        cursor: cursor,
        status: status,
        search: search,
      );
      return Ok(_mapPage(rawPage));
    } catch (error) {
      return Err(_mapExceptionToFailure(error));
    }
  }

  OffsetPage<RideHistory> _mapPage(OffsetPage<Map<String, dynamic>> rawPage) {
    return OffsetPage<RideHistory>(
      items: rawPage.items.map(_mapToModel).toList(growable: false),
      hasMore: rawPage.hasMore,
      nextOffset: rawPage.nextOffset,
      nextCursor: rawPage.nextCursor,
    );
  }

  RideHistory _mapToModel(Map<String, dynamic> raw) {
    final rawTimestamp = raw['completed_at'] ?? raw['created_at'];
    final recordedAt = _parseCreatedAt(rawTimestamp);
    return RideHistory(
      id: SafeParse.toStringValue(raw['id']),
      bookingReference: SafeParse.toStringValue(raw['booking_reference']),
      pickup: _shortenAddress(SafeParse.toStringValue(raw['pickup_name'])),
      destination: _shortenAddress(
        SafeParse.toStringValue(raw['dropoff_name']),
      ),
      pickupLat: SafeParse.toDouble(raw['pickup_latitude']),
      pickupLng: SafeParse.toDouble(raw['pickup_longitude']),
      destLat: SafeParse.toDouble(raw['dropoff_latitude']),
      destLng: SafeParse.toDouble(raw['dropoff_longitude']),
      date: _formatCreatedAt(rawTimestamp, recordedAt),
      recordedAt: recordedAt,
      price: _formatPrice(raw['fare'], raw['fare_amount']),
      status: SafeParse.toStringValue(raw['status'], 'unknown'),
      driverId: SafeParse.toStringValue(raw['driver_id']),
      driverName: _firstNonEmpty(raw['driver_name'], raw['driverName']),
      vehiclePlate: _firstNonEmpty(raw['plate_number'], raw['plateNumber']),
      vehicleType: _firstNonEmpty(raw['vehicle_type'], raw['vehicleType']),
    );
  }

  DateTime? _parseCreatedAt(Object? createdAt) {
    if (createdAt == null) return null;
    if (createdAt is DateTime) return createdAt.toLocal();
    return DateTime.tryParse(createdAt.toString())?.toLocal();
  }

  String _formatCreatedAt(Object? createdAt, DateTime? parsed) {
    if (createdAt == null) return '';
    if (parsed == null) return createdAt.toString();
    final hour = parsed.hour % 12 == 0 ? 12 : parsed.hour % 12;
    final paddedMinute = parsed.minute.toString().padLeft(2, '0');
    final meridiemPeriod = parsed.hour < 12 ? 'AM' : 'PM';
    return '${_monthAbbreviations[parsed.month - 1]} ${parsed.day}, $hour:$paddedMinute $meridiemPeriod';
  }

  String _formatPrice(Object? price, Object? fareAmount) {
    final fareDouble = price != null
        ? SafeParse.toDouble(price)
        : SafeParse.toDouble(fareAmount) / 100;
    return formatPesoAmount(fareDouble);
  }

  String _firstNonEmpty(Object? primary, Object? fallback) {
    final primaryValue = SafeParse.toStringValue(primary).trim();
    if (primaryValue.isNotEmpty) return primaryValue;
    return SafeParse.toStringValue(fallback).trim();
  }
}
