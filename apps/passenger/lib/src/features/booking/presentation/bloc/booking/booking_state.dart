part of 'booking_bloc.dart';

@freezed
sealed class BookingState with _$BookingState {
  const factory BookingState.initial() = BookingInitial;

  const factory BookingState.findingNearestDriver({
    required BidSessionTrip trip,
    required double pickupLat,
    required double pickupLng,
  }) = FindingNearestDriver;

  const factory BookingState.findingNearbyDrivers({
    required BidSessionTrip trip,
    required double pickupLat,
    required double pickupLng,
    double? distanceKm,
    double? durationMinutes,
    @Default(<Driver>[]) List<Driver> drivers,
    @Default(false) bool hasLoaded,
    @Default(false) bool isLoading,
    String? errorMessage,
  }) = BookingFindingNearbyDrivers;

  const factory BookingState.nearestDriverFound({
    required Driver driver,
    @Default(<Driver>[]) List<Driver> nearbyDrivers,
    int? totalTrips,
    String? reviewedDriverId,
    @Default(<DriverReview>[]) List<DriverReview> reviews,
    @Default(false) bool isLoadingReviews,
    required BidSessionTrip trip,
    required double pickupLat,
    required double pickupLng,
  }) = NearestDriverFound;

  const factory BookingState.searching({
    required bool isDirect,
    Driver? targetDriver,
    String? sessionId,
    @Default('') String bookingReference,
    DateTime? expiresAt,
    String? refreshError,
  }) = BookingSearching;

  const factory BookingState.offersReceived({
    required List<BookingOffer> offers,
    required bool isDirect,
    Driver? targetDriver,
    String? sessionId,
    @Default('') String bookingReference,
    DateTime? expiresAt,
    String? refreshError,
  }) = BookingOffersReceived;

  const factory BookingState.driverMatched({
    required DriverMatchResult matchResult,
    String? rideId,
  }) = BookingDriverMatched;

  const factory BookingState.sessionRecoveryInProgress({
    required String sessionId,
    @Default('') String bookingReference,
  }) = BookingSessionRecoveryInProgress;

  const factory BookingState.sessionRecoveryFailure({
    required String sessionId,
    @Default('') String bookingReference,
    required String message,
  }) = BookingSessionRecoveryFailure;

  const factory BookingState.rideRecovered({
    required String sessionId,
    required String rideId,
    @Default('') String bookingReference,
  }) = BookingRideRecovered;

  const factory BookingState.canceled() = BookingCanceled;

  const factory BookingState.failure(
    String message, {
    @Default(false) bool isNoDriverFound,
    @Default(false) bool isDriverDeclined,
    @Default(false) bool isRequestExpired,
    String? sessionId,
    @Default('') String bookingReference,
  }) = BookingFailure;
}

extension NearestDriverFoundReviews on NearestDriverFound {
  String get reviewsDriverId => reviewedDriverId ?? driver.id;
}

@freezed
abstract class ActiveDriverSearch with _$ActiveDriverSearch {
  const factory ActiveDriverSearch({
    required BidSessionTrip trip,
    required double pickupLat,
    required double pickupLng,
    double? distanceKm,
    double? durationMinutes,
  }) = _ActiveDriverSearch;
}

@freezed
abstract class DriverMatchResult with _$DriverMatchResult {
  const factory DriverMatchResult({
    required String driverId,
    required String driverName,
    required String vehicleType,
    required String plateNumber,
    required double proposedFare,
    String? driverRating,
  }) = _DriverMatchResult;
}

extension BookingStateModernApi on BookingState {
  String get publicBookingReference => switch (this) {
    BookingSearching(:final bookingReference) ||
    BookingOffersReceived(:final bookingReference) ||
    BookingFailure(:final bookingReference) ||
    BookingSessionRecoveryInProgress(:final bookingReference) ||
    BookingSessionRecoveryFailure(:final bookingReference) ||
    BookingRideRecovered(:final bookingReference) => bookingReference,
    _ => '',
  };

  String get statusMessage => switch (this) {
    BookingInitial() => 'Ready to request a short hop.',
    FindingNearestDriver() => 'Locating nearest driver.',
    BookingFindingNearbyDrivers() => 'Looking for nearby drivers.',
    NearestDriverFound(:final driver) => '${driver.displayName} is nearby.',
    BookingSearching(:final sessionId) when sessionId == null =>
      'Sending your request.',
    BookingSearching(:final isDirect, :final targetDriver) when isDirect =>
      'Waiting for ${targetDriver?.displayName ?? 'your driver'}.',
    BookingSearching() => 'Finding your driver.',
    BookingOffersReceived(:final offers, :final isDirect, :final targetDriver)
        when offers.isEmpty && isDirect =>
      'Waiting for ${targetDriver?.displayName ?? 'your driver'}.',
    BookingOffersReceived(:final offers) when offers.isEmpty =>
      'Finding your driver.',
    BookingOffersReceived(:final offers) =>
      '${offers.length} driver offers available.',
    BookingDriverMatched(:final matchResult) =>
      '${matchResult.driverName} is on the way.',
    BookingSessionRecoveryInProgress(:final sessionId) when sessionId.isEmpty =>
      'Sending your request.',
    BookingSessionRecoveryInProgress() => 'Checking your active request.',
    BookingSessionRecoveryFailure(:final message) => message,
    BookingRideRecovered() => 'Your ride was accepted.',
    BookingCanceled() => 'Booking cancelled.',
    BookingFailure(:final message) => message,
  };

  RideCoordinates? get pickupCoordinates => switch (this) {
    FindingNearestDriver(:final pickupLat, :final pickupLng) => (
      pickupLat,
      pickupLng,
    ),
    BookingFindingNearbyDrivers(:final pickupLat, :final pickupLng) => (
      pickupLat,
      pickupLng,
    ),
    NearestDriverFound(:final pickupLat, :final pickupLng) => (
      pickupLat,
      pickupLng,
    ),
    _ => null,
  };

  bool get isBlockingBooking => switch (this) {
    FindingNearestDriver() ||
    BookingFindingNearbyDrivers() ||
    NearestDriverFound() ||
    BookingSearching() ||
    BookingOffersReceived() ||
    BookingDriverMatched() ||
    BookingRideRecovered() ||
    BookingSessionRecoveryInProgress() ||
    BookingSessionRecoveryFailure() => true,
    BookingInitial() || BookingCanceled() || BookingFailure() => false,
  };

  bool get isNoDriverOrTimedOutFailure => switch (this) {
    BookingFailure(
      :final isNoDriverFound,
      :final isRequestExpired,
      :final isDriverDeclined,
    ) =>
      isNoDriverFound || isRequestExpired || isDriverDeclined,
    _ => false,
  };
}
