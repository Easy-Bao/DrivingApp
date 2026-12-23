import 'package:driver/src/features/active_ride/active_ride.dart';
import 'package:driver/src/features/dashboard/domain/entities/dashboard_stats.dart';
import 'package:driver/src/features/dashboard/domain/entities/dispatch_snapshot.dart';
import 'package:foundation/foundation.dart';

abstract interface class DashboardRepository {
  Future<Result<bool, Failure>> getPersistedOnlineStatus();

  Future<Result<void, Failure>> updateOnlineStatus({
    required bool isOnline,
    required double lat,
    required double lng,
    bool forceLocalOffline = false,
  });

  Future<Result<void, Failure>> recordActivity() async => const Ok(null);

  Future<Result<void, Failure>> publishDriverLocation({
    required double lat,
    required double lng,
  }) async => const Ok(null);

  Future<Result<DashboardStats, Failure>> getDashboardStats();

  Future<Result<DispatchSnapshot, Failure>> getDispatchSnapshot({
    bool includeOffers = true,
    int limit = 10,
  });

  Future<Result<void, Failure>> submitRideOffer({
    required String sessionId,
    required double farePesos,
  });

  Future<Result<RideSnapshot, Failure>> fetchRide(String rideId);

  Future<Result<void, Failure>> declineRideRequest(String sessionId);

  Future<Result<void, Failure>> withdrawRideOffer(String sessionId);
}

extension DashboardRepositoryResultApi on DashboardRepository {
  Future<Result<bool, DomainFailure>> getPersistedOnlineStatusResult() {
    return captureResult(
      getPersistedOnlineStatus,
      message: 'Unable to change your online status. Try again.',
    );
  }

  Future<Result<void, DomainFailure>> updateOnlineStatusResult({
    required bool isOnline,
    required double lat,
    required double lng,
    bool forceLocalOffline = false,
  }) {
    return captureResult(
      () => updateOnlineStatus(
        isOnline: isOnline,
        lat: lat,
        lng: lng,
        forceLocalOffline: forceLocalOffline,
      ),
      message: 'Unable to change your online status. Try again.',
    );
  }

  Future<Result<void, DomainFailure>> recordActivityResult() {
    return captureResult(
      recordActivity,
      message: 'Unable to record driver activity.',
    );
  }

  Future<Result<void, DomainFailure>> publishDriverLocationResult({
    required double lat,
    required double lng,
  }) {
    return captureResult(
      () => publishDriverLocation(lat: lat, lng: lng),
      message: 'Unable to share your location. Try again.',
    );
  }

  Future<Result<DashboardStats, DomainFailure>> getDashboardStatsResult() {
    return captureResult(
      getDashboardStats,
      message: 'Unable to load your stats. Try again.',
    );
  }

  Future<Result<DispatchSnapshot, DomainFailure>> getDispatchSnapshotResult({
    bool includeOffers = true,
    int limit = 10,
  }) {
    return captureResult(
      () => getDispatchSnapshot(includeOffers: includeOffers, limit: limit),
      message: 'Unable to load your requests. Try again.',
    );
  }

  Future<Result<void, DomainFailure>> submitRideOfferResult({
    required String sessionId,
    required double farePesos,
  }) {
    return captureResult(
      () => submitRideOffer(sessionId: sessionId, farePesos: farePesos),
      message: 'Unable to send your offer. Try again.',
    );
  }

  Future<Result<void, DomainFailure>> declineRideRequestResult(
    String sessionId,
  ) => captureResult(
    () => declineRideRequest(sessionId),
    message: 'Unable to decline this request. Try again.',
  );

  Future<Result<void, DomainFailure>> withdrawRideOfferResult(
    String sessionId,
  ) => captureResult(
    () => withdrawRideOffer(sessionId),
    message: 'Unable to withdraw your offer. Try again.',
  );

  Future<Result<RideSnapshot, DomainFailure>> fetchRideResult(String rideId) {
    return captureResult(
      () => fetchRide(rideId),
      message: 'Unable to load this ride right now.',
    );
  }
}
