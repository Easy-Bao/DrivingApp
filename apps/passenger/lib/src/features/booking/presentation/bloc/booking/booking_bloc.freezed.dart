// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'booking_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BookingState {
  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is BookingState);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'BookingState()';
  }
}

/// @nodoc
class $BookingStateCopyWith<$Res> {
  $BookingStateCopyWith(BookingState _, $Res Function(BookingState) __);
}

/// @nodoc

class BookingInitial implements BookingState {
  const BookingInitial();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is BookingInitial);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'BookingState.initial()';
  }
}

/// @nodoc

class FindingNearestDriver implements BookingState {
  const FindingNearestDriver({
    required this.trip,
    required this.pickupLat,
    required this.pickupLng,
  });

  final BidSessionTrip trip;
  final double pickupLat;
  final double pickupLng;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $FindingNearestDriverCopyWith<FindingNearestDriver> get copyWith =>
      _$FindingNearestDriverCopyWithImpl<FindingNearestDriver>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is FindingNearestDriver &&
            (identical(other.trip, trip) || other.trip == trip) &&
            (identical(other.pickupLat, pickupLat) ||
                other.pickupLat == pickupLat) &&
            (identical(other.pickupLng, pickupLng) ||
                other.pickupLng == pickupLng));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, trip, pickupLat, pickupLng);
  }

  @override
  String toString() {
    return 'BookingState.findingNearestDriver(trip: $trip, pickupLat: $pickupLat, pickupLng: $pickupLng)';
  }
}

/// @nodoc
abstract mixin class $FindingNearestDriverCopyWith<$Res>
    implements $BookingStateCopyWith<$Res> {
  factory $FindingNearestDriverCopyWith(
    FindingNearestDriver value,
    $Res Function(FindingNearestDriver) _then,
  ) = _$FindingNearestDriverCopyWithImpl;
  @useResult
  $Res call({BidSessionTrip trip, double pickupLat, double pickupLng});

  $BidSessionTripCopyWith<$Res> get trip;
}

/// @nodoc
class _$FindingNearestDriverCopyWithImpl<$Res>
    implements $FindingNearestDriverCopyWith<$Res> {
  _$FindingNearestDriverCopyWithImpl(this._self, this._then);

  final FindingNearestDriver _self;
  final $Res Function(FindingNearestDriver) _then;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? trip = null,
    Object? pickupLat = null,
    Object? pickupLng = null,
  }) {
    return _then(
      FindingNearestDriver(
        trip: null == trip
            ? _self.trip
            : trip // ignore: cast_nullable_to_non_nullable
                  as BidSessionTrip,
        pickupLat: null == pickupLat
            ? _self.pickupLat
            : pickupLat // ignore: cast_nullable_to_non_nullable
                  as double,
        pickupLng: null == pickupLng
            ? _self.pickupLng
            : pickupLng // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $BidSessionTripCopyWith<$Res> get trip {
    return $BidSessionTripCopyWith<$Res>(_self.trip, (value) {
      return _then(_self.copyWith(trip: value));
    });
  }
}

/// @nodoc

class BookingFindingNearbyDrivers implements BookingState {
  const BookingFindingNearbyDrivers({
    required this.trip,
    required this.pickupLat,
    required this.pickupLng,
    this.distanceKm,
    this.durationMinutes,
    List<Driver> drivers = const <Driver>[],
    this.hasLoaded = false,
    this.isLoading = false,
    this.errorMessage,
  }) : _drivers = drivers;

  final BidSessionTrip trip;
  final double pickupLat;
  final double pickupLng;
  final double? distanceKm;
  final double? durationMinutes;
  final List<Driver> _drivers;
  @JsonKey()
  List<Driver> get drivers {
    if (_drivers is EqualUnmodifiableListView) return _drivers;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_drivers);
  }

  @JsonKey()
  final bool hasLoaded;
  @JsonKey()
  final bool isLoading;
  final String? errorMessage;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $BookingFindingNearbyDriversCopyWith<BookingFindingNearbyDrivers>
  get copyWith =>
      _$BookingFindingNearbyDriversCopyWithImpl<BookingFindingNearbyDrivers>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is BookingFindingNearbyDrivers &&
            (identical(other.trip, trip) || other.trip == trip) &&
            (identical(other.pickupLat, pickupLat) ||
                other.pickupLat == pickupLat) &&
            (identical(other.pickupLng, pickupLng) ||
                other.pickupLng == pickupLng) &&
            (identical(other.distanceKm, distanceKm) ||
                other.distanceKm == distanceKm) &&
            (identical(other.durationMinutes, durationMinutes) ||
                other.durationMinutes == durationMinutes) &&
            const DeepCollectionEquality().equals(other.drivers, _drivers) &&
            (identical(other.hasLoaded, hasLoaded) ||
                other.hasLoaded == hasLoaded) &&
            (identical(other.isLoading, isLoading) ||
                other.isLoading == isLoading) &&
            (identical(other.errorMessage, errorMessage) ||
                other.errorMessage == errorMessage));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      trip,
      pickupLat,
      pickupLng,
      distanceKm,
      durationMinutes,
      const DeepCollectionEquality().hash(_drivers),
      hasLoaded,
      isLoading,
      errorMessage,
    );
  }

  @override
  String toString() {
    return 'BookingState.findingNearbyDrivers(trip: $trip, pickupLat: $pickupLat, pickupLng: $pickupLng, distanceKm: $distanceKm, durationMinutes: $durationMinutes, drivers: $drivers, hasLoaded: $hasLoaded, isLoading: $isLoading, errorMessage: $errorMessage)';
  }
}

/// @nodoc
abstract mixin class $BookingFindingNearbyDriversCopyWith<$Res>
    implements $BookingStateCopyWith<$Res> {
  factory $BookingFindingNearbyDriversCopyWith(
    BookingFindingNearbyDrivers value,
    $Res Function(BookingFindingNearbyDrivers) _then,
  ) = _$BookingFindingNearbyDriversCopyWithImpl;
  @useResult
  $Res call({
    BidSessionTrip trip,
    double pickupLat,
    double pickupLng,
    double? distanceKm,
    double? durationMinutes,
    List<Driver> drivers,
    bool hasLoaded,
    bool isLoading,
    String? errorMessage,
  });

  $BidSessionTripCopyWith<$Res> get trip;
}

/// @nodoc
class _$BookingFindingNearbyDriversCopyWithImpl<$Res>
    implements $BookingFindingNearbyDriversCopyWith<$Res> {
  _$BookingFindingNearbyDriversCopyWithImpl(this._self, this._then);

  final BookingFindingNearbyDrivers _self;
  final $Res Function(BookingFindingNearbyDrivers) _then;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? trip = null,
    Object? pickupLat = null,
    Object? pickupLng = null,
    Object? distanceKm = freezed,
    Object? durationMinutes = freezed,
    Object? drivers = null,
    Object? hasLoaded = null,
    Object? isLoading = null,
    Object? errorMessage = freezed,
  }) {
    return _then(
      BookingFindingNearbyDrivers(
        trip: null == trip
            ? _self.trip
            : trip // ignore: cast_nullable_to_non_nullable
                  as BidSessionTrip,
        pickupLat: null == pickupLat
            ? _self.pickupLat
            : pickupLat // ignore: cast_nullable_to_non_nullable
                  as double,
        pickupLng: null == pickupLng
            ? _self.pickupLng
            : pickupLng // ignore: cast_nullable_to_non_nullable
                  as double,
        distanceKm: freezed == distanceKm
            ? _self.distanceKm
            : distanceKm // ignore: cast_nullable_to_non_nullable
                  as double?,
        durationMinutes: freezed == durationMinutes
            ? _self.durationMinutes
            : durationMinutes // ignore: cast_nullable_to_non_nullable
                  as double?,
        drivers: null == drivers
            ? _self._drivers
            : drivers // ignore: cast_nullable_to_non_nullable
                  as List<Driver>,
        hasLoaded: null == hasLoaded
            ? _self.hasLoaded
            : hasLoaded // ignore: cast_nullable_to_non_nullable
                  as bool,
        isLoading: null == isLoading
            ? _self.isLoading
            : isLoading // ignore: cast_nullable_to_non_nullable
                  as bool,
        errorMessage: freezed == errorMessage
            ? _self.errorMessage
            : errorMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $BidSessionTripCopyWith<$Res> get trip {
    return $BidSessionTripCopyWith<$Res>(_self.trip, (value) {
      return _then(_self.copyWith(trip: value));
    });
  }
}

/// @nodoc

class NearestDriverFound implements BookingState {
  const NearestDriverFound({
    required this.driver,
    List<Driver> nearbyDrivers = const <Driver>[],
    this.totalTrips,
    this.reviewedDriverId,
    List<DriverReview> reviews = const <DriverReview>[],
    this.isLoadingReviews = false,
    required this.trip,
    required this.pickupLat,
    required this.pickupLng,
  }) : _nearbyDrivers = nearbyDrivers,
       _reviews = reviews;

  final Driver driver;
  final List<Driver> _nearbyDrivers;
  @JsonKey()
  List<Driver> get nearbyDrivers {
    if (_nearbyDrivers is EqualUnmodifiableListView) return _nearbyDrivers;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_nearbyDrivers);
  }

  final int? totalTrips;
  final String? reviewedDriverId;
  final List<DriverReview> _reviews;
  @JsonKey()
  List<DriverReview> get reviews {
    if (_reviews is EqualUnmodifiableListView) return _reviews;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_reviews);
  }

  @JsonKey()
  final bool isLoadingReviews;
  final BidSessionTrip trip;
  final double pickupLat;
  final double pickupLng;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $NearestDriverFoundCopyWith<NearestDriverFound> get copyWith =>
      _$NearestDriverFoundCopyWithImpl<NearestDriverFound>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is NearestDriverFound &&
            (identical(other.driver, driver) || other.driver == driver) &&
            const DeepCollectionEquality().equals(
              other.nearbyDrivers,
              _nearbyDrivers,
            ) &&
            (identical(other.totalTrips, totalTrips) ||
                other.totalTrips == totalTrips) &&
            (identical(other.reviewedDriverId, reviewedDriverId) ||
                other.reviewedDriverId == reviewedDriverId) &&
            const DeepCollectionEquality().equals(other.reviews, _reviews) &&
            (identical(other.isLoadingReviews, isLoadingReviews) ||
                other.isLoadingReviews == isLoadingReviews) &&
            (identical(other.trip, trip) || other.trip == trip) &&
            (identical(other.pickupLat, pickupLat) ||
                other.pickupLat == pickupLat) &&
            (identical(other.pickupLng, pickupLng) ||
                other.pickupLng == pickupLng));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      driver,
      const DeepCollectionEquality().hash(_nearbyDrivers),
      totalTrips,
      reviewedDriverId,
      const DeepCollectionEquality().hash(_reviews),
      isLoadingReviews,
      trip,
      pickupLat,
      pickupLng,
    );
  }

  @override
  String toString() {
    return 'BookingState.nearestDriverFound(driver: $driver, nearbyDrivers: $nearbyDrivers, totalTrips: $totalTrips, reviewedDriverId: $reviewedDriverId, reviews: $reviews, isLoadingReviews: $isLoadingReviews, trip: $trip, pickupLat: $pickupLat, pickupLng: $pickupLng)';
  }
}

/// @nodoc
abstract mixin class $NearestDriverFoundCopyWith<$Res>
    implements $BookingStateCopyWith<$Res> {
  factory $NearestDriverFoundCopyWith(
    NearestDriverFound value,
    $Res Function(NearestDriverFound) _then,
  ) = _$NearestDriverFoundCopyWithImpl;
  @useResult
  $Res call({
    Driver driver,
    List<Driver> nearbyDrivers,
    int? totalTrips,
    String? reviewedDriverId,
    List<DriverReview> reviews,
    bool isLoadingReviews,
    BidSessionTrip trip,
    double pickupLat,
    double pickupLng,
  });

  $DriverCopyWith<$Res> get driver;
  $BidSessionTripCopyWith<$Res> get trip;
}

/// @nodoc
class _$NearestDriverFoundCopyWithImpl<$Res>
    implements $NearestDriverFoundCopyWith<$Res> {
  _$NearestDriverFoundCopyWithImpl(this._self, this._then);

  final NearestDriverFound _self;
  final $Res Function(NearestDriverFound) _then;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? driver = null,
    Object? nearbyDrivers = null,
    Object? totalTrips = freezed,
    Object? reviewedDriverId = freezed,
    Object? reviews = null,
    Object? isLoadingReviews = null,
    Object? trip = null,
    Object? pickupLat = null,
    Object? pickupLng = null,
  }) {
    return _then(
      NearestDriverFound(
        driver: null == driver
            ? _self.driver
            : driver // ignore: cast_nullable_to_non_nullable
                  as Driver,
        nearbyDrivers: null == nearbyDrivers
            ? _self._nearbyDrivers
            : nearbyDrivers // ignore: cast_nullable_to_non_nullable
                  as List<Driver>,
        totalTrips: freezed == totalTrips
            ? _self.totalTrips
            : totalTrips // ignore: cast_nullable_to_non_nullable
                  as int?,
        reviewedDriverId: freezed == reviewedDriverId
            ? _self.reviewedDriverId
            : reviewedDriverId // ignore: cast_nullable_to_non_nullable
                  as String?,
        reviews: null == reviews
            ? _self._reviews
            : reviews // ignore: cast_nullable_to_non_nullable
                  as List<DriverReview>,
        isLoadingReviews: null == isLoadingReviews
            ? _self.isLoadingReviews
            : isLoadingReviews // ignore: cast_nullable_to_non_nullable
                  as bool,
        trip: null == trip
            ? _self.trip
            : trip // ignore: cast_nullable_to_non_nullable
                  as BidSessionTrip,
        pickupLat: null == pickupLat
            ? _self.pickupLat
            : pickupLat // ignore: cast_nullable_to_non_nullable
                  as double,
        pickupLng: null == pickupLng
            ? _self.pickupLng
            : pickupLng // ignore: cast_nullable_to_non_nullable
                  as double,
      ),
    );
  }

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $DriverCopyWith<$Res> get driver {
    return $DriverCopyWith<$Res>(_self.driver, (value) {
      return _then(_self.copyWith(driver: value));
    });
  }

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $BidSessionTripCopyWith<$Res> get trip {
    return $BidSessionTripCopyWith<$Res>(_self.trip, (value) {
      return _then(_self.copyWith(trip: value));
    });
  }
}

/// @nodoc

class BookingSearching implements BookingState {
  const BookingSearching({
    required this.isDirect,
    this.targetDriver,
    this.sessionId,
    this.bookingReference = '',
    this.expiresAt,
    this.refreshError,
  });

  final bool isDirect;
  final Driver? targetDriver;
  final String? sessionId;
  @JsonKey()
  final String bookingReference;
  final DateTime? expiresAt;
  final String? refreshError;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $BookingSearchingCopyWith<BookingSearching> get copyWith =>
      _$BookingSearchingCopyWithImpl<BookingSearching>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is BookingSearching &&
            (identical(other.isDirect, isDirect) ||
                other.isDirect == isDirect) &&
            (identical(other.targetDriver, targetDriver) ||
                other.targetDriver == targetDriver) &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.bookingReference, bookingReference) ||
                other.bookingReference == bookingReference) &&
            (identical(other.expiresAt, expiresAt) ||
                other.expiresAt == expiresAt) &&
            (identical(other.refreshError, refreshError) ||
                other.refreshError == refreshError));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      isDirect,
      targetDriver,
      sessionId,
      bookingReference,
      expiresAt,
      refreshError,
    );
  }

  @override
  String toString() {
    return 'BookingState.searching(isDirect: $isDirect, targetDriver: $targetDriver, sessionId: $sessionId, bookingReference: $bookingReference, expiresAt: $expiresAt, refreshError: $refreshError)';
  }
}

/// @nodoc
abstract mixin class $BookingSearchingCopyWith<$Res>
    implements $BookingStateCopyWith<$Res> {
  factory $BookingSearchingCopyWith(
    BookingSearching value,
    $Res Function(BookingSearching) _then,
  ) = _$BookingSearchingCopyWithImpl;
  @useResult
  $Res call({
    bool isDirect,
    Driver? targetDriver,
    String? sessionId,
    String bookingReference,
    DateTime? expiresAt,
    String? refreshError,
  });

  $DriverCopyWith<$Res>? get targetDriver;
}

/// @nodoc
class _$BookingSearchingCopyWithImpl<$Res>
    implements $BookingSearchingCopyWith<$Res> {
  _$BookingSearchingCopyWithImpl(this._self, this._then);

  final BookingSearching _self;
  final $Res Function(BookingSearching) _then;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? isDirect = null,
    Object? targetDriver = freezed,
    Object? sessionId = freezed,
    Object? bookingReference = null,
    Object? expiresAt = freezed,
    Object? refreshError = freezed,
  }) {
    return _then(
      BookingSearching(
        isDirect: null == isDirect
            ? _self.isDirect
            : isDirect // ignore: cast_nullable_to_non_nullable
                  as bool,
        targetDriver: freezed == targetDriver
            ? _self.targetDriver
            : targetDriver // ignore: cast_nullable_to_non_nullable
                  as Driver?,
        sessionId: freezed == sessionId
            ? _self.sessionId
            : sessionId // ignore: cast_nullable_to_non_nullable
                  as String?,
        bookingReference: null == bookingReference
            ? _self.bookingReference
            : bookingReference // ignore: cast_nullable_to_non_nullable
                  as String,
        expiresAt: freezed == expiresAt
            ? _self.expiresAt
            : expiresAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        refreshError: freezed == refreshError
            ? _self.refreshError
            : refreshError // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $DriverCopyWith<$Res>? get targetDriver {
    if (_self.targetDriver == null) {
      return null;
    }

    return $DriverCopyWith<$Res>(_self.targetDriver!, (value) {
      return _then(_self.copyWith(targetDriver: value));
    });
  }
}

/// @nodoc

class BookingOffersReceived implements BookingState {
  const BookingOffersReceived({
    required List<BookingOffer> offers,
    required this.isDirect,
    this.targetDriver,
    this.sessionId,
    this.bookingReference = '',
    this.expiresAt,
    this.refreshError,
  }) : _offers = offers;

  final List<BookingOffer> _offers;
  List<BookingOffer> get offers {
    if (_offers is EqualUnmodifiableListView) return _offers;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_offers);
  }

  final bool isDirect;
  final Driver? targetDriver;
  final String? sessionId;
  @JsonKey()
  final String bookingReference;
  final DateTime? expiresAt;
  final String? refreshError;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $BookingOffersReceivedCopyWith<BookingOffersReceived> get copyWith =>
      _$BookingOffersReceivedCopyWithImpl<BookingOffersReceived>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is BookingOffersReceived &&
            const DeepCollectionEquality().equals(other.offers, _offers) &&
            (identical(other.isDirect, isDirect) ||
                other.isDirect == isDirect) &&
            (identical(other.targetDriver, targetDriver) ||
                other.targetDriver == targetDriver) &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.bookingReference, bookingReference) ||
                other.bookingReference == bookingReference) &&
            (identical(other.expiresAt, expiresAt) ||
                other.expiresAt == expiresAt) &&
            (identical(other.refreshError, refreshError) ||
                other.refreshError == refreshError));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      const DeepCollectionEquality().hash(_offers),
      isDirect,
      targetDriver,
      sessionId,
      bookingReference,
      expiresAt,
      refreshError,
    );
  }

  @override
  String toString() {
    return 'BookingState.offersReceived(offers: $offers, isDirect: $isDirect, targetDriver: $targetDriver, sessionId: $sessionId, bookingReference: $bookingReference, expiresAt: $expiresAt, refreshError: $refreshError)';
  }
}

/// @nodoc
abstract mixin class $BookingOffersReceivedCopyWith<$Res>
    implements $BookingStateCopyWith<$Res> {
  factory $BookingOffersReceivedCopyWith(
    BookingOffersReceived value,
    $Res Function(BookingOffersReceived) _then,
  ) = _$BookingOffersReceivedCopyWithImpl;
  @useResult
  $Res call({
    List<BookingOffer> offers,
    bool isDirect,
    Driver? targetDriver,
    String? sessionId,
    String bookingReference,
    DateTime? expiresAt,
    String? refreshError,
  });

  $DriverCopyWith<$Res>? get targetDriver;
}

/// @nodoc
class _$BookingOffersReceivedCopyWithImpl<$Res>
    implements $BookingOffersReceivedCopyWith<$Res> {
  _$BookingOffersReceivedCopyWithImpl(this._self, this._then);

  final BookingOffersReceived _self;
  final $Res Function(BookingOffersReceived) _then;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? offers = null,
    Object? isDirect = null,
    Object? targetDriver = freezed,
    Object? sessionId = freezed,
    Object? bookingReference = null,
    Object? expiresAt = freezed,
    Object? refreshError = freezed,
  }) {
    return _then(
      BookingOffersReceived(
        offers: null == offers
            ? _self._offers
            : offers // ignore: cast_nullable_to_non_nullable
                  as List<BookingOffer>,
        isDirect: null == isDirect
            ? _self.isDirect
            : isDirect // ignore: cast_nullable_to_non_nullable
                  as bool,
        targetDriver: freezed == targetDriver
            ? _self.targetDriver
            : targetDriver // ignore: cast_nullable_to_non_nullable
                  as Driver?,
        sessionId: freezed == sessionId
            ? _self.sessionId
            : sessionId // ignore: cast_nullable_to_non_nullable
                  as String?,
        bookingReference: null == bookingReference
            ? _self.bookingReference
            : bookingReference // ignore: cast_nullable_to_non_nullable
                  as String,
        expiresAt: freezed == expiresAt
            ? _self.expiresAt
            : expiresAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        refreshError: freezed == refreshError
            ? _self.refreshError
            : refreshError // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $DriverCopyWith<$Res>? get targetDriver {
    if (_self.targetDriver == null) {
      return null;
    }

    return $DriverCopyWith<$Res>(_self.targetDriver!, (value) {
      return _then(_self.copyWith(targetDriver: value));
    });
  }
}

/// @nodoc

class BookingDriverMatched implements BookingState {
  const BookingDriverMatched({required this.matchResult, this.rideId});

  final DriverMatchResult matchResult;
  final String? rideId;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $BookingDriverMatchedCopyWith<BookingDriverMatched> get copyWith =>
      _$BookingDriverMatchedCopyWithImpl<BookingDriverMatched>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is BookingDriverMatched &&
            (identical(other.matchResult, matchResult) ||
                other.matchResult == matchResult) &&
            (identical(other.rideId, rideId) || other.rideId == rideId));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, matchResult, rideId);
  }

  @override
  String toString() {
    return 'BookingState.driverMatched(matchResult: $matchResult, rideId: $rideId)';
  }
}

/// @nodoc
abstract mixin class $BookingDriverMatchedCopyWith<$Res>
    implements $BookingStateCopyWith<$Res> {
  factory $BookingDriverMatchedCopyWith(
    BookingDriverMatched value,
    $Res Function(BookingDriverMatched) _then,
  ) = _$BookingDriverMatchedCopyWithImpl;
  @useResult
  $Res call({DriverMatchResult matchResult, String? rideId});

  $DriverMatchResultCopyWith<$Res> get matchResult;
}

/// @nodoc
class _$BookingDriverMatchedCopyWithImpl<$Res>
    implements $BookingDriverMatchedCopyWith<$Res> {
  _$BookingDriverMatchedCopyWithImpl(this._self, this._then);

  final BookingDriverMatched _self;
  final $Res Function(BookingDriverMatched) _then;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? matchResult = null, Object? rideId = freezed}) {
    return _then(
      BookingDriverMatched(
        matchResult: null == matchResult
            ? _self.matchResult
            : matchResult // ignore: cast_nullable_to_non_nullable
                  as DriverMatchResult,
        rideId: freezed == rideId
            ? _self.rideId
            : rideId // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $DriverMatchResultCopyWith<$Res> get matchResult {
    return $DriverMatchResultCopyWith<$Res>(_self.matchResult, (value) {
      return _then(_self.copyWith(matchResult: value));
    });
  }
}

/// @nodoc

class BookingSessionRecoveryInProgress implements BookingState {
  const BookingSessionRecoveryInProgress({
    required this.sessionId,
    this.bookingReference = '',
  });

  final String sessionId;
  @JsonKey()
  final String bookingReference;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $BookingSessionRecoveryInProgressCopyWith<BookingSessionRecoveryInProgress>
  get copyWith =>
      _$BookingSessionRecoveryInProgressCopyWithImpl<
        BookingSessionRecoveryInProgress
      >(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is BookingSessionRecoveryInProgress &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.bookingReference, bookingReference) ||
                other.bookingReference == bookingReference));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, sessionId, bookingReference);
  }

  @override
  String toString() {
    return 'BookingState.sessionRecoveryInProgress(sessionId: $sessionId, bookingReference: $bookingReference)';
  }
}

/// @nodoc
abstract mixin class $BookingSessionRecoveryInProgressCopyWith<$Res>
    implements $BookingStateCopyWith<$Res> {
  factory $BookingSessionRecoveryInProgressCopyWith(
    BookingSessionRecoveryInProgress value,
    $Res Function(BookingSessionRecoveryInProgress) _then,
  ) = _$BookingSessionRecoveryInProgressCopyWithImpl;
  @useResult
  $Res call({String sessionId, String bookingReference});
}

/// @nodoc
class _$BookingSessionRecoveryInProgressCopyWithImpl<$Res>
    implements $BookingSessionRecoveryInProgressCopyWith<$Res> {
  _$BookingSessionRecoveryInProgressCopyWithImpl(this._self, this._then);

  final BookingSessionRecoveryInProgress _self;
  final $Res Function(BookingSessionRecoveryInProgress) _then;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({Object? sessionId = null, Object? bookingReference = null}) {
    return _then(
      BookingSessionRecoveryInProgress(
        sessionId: null == sessionId
            ? _self.sessionId
            : sessionId // ignore: cast_nullable_to_non_nullable
                  as String,
        bookingReference: null == bookingReference
            ? _self.bookingReference
            : bookingReference // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class BookingSessionRecoveryFailure implements BookingState {
  const BookingSessionRecoveryFailure({
    required this.sessionId,
    this.bookingReference = '',
    required this.message,
  });

  final String sessionId;
  @JsonKey()
  final String bookingReference;
  final String message;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $BookingSessionRecoveryFailureCopyWith<BookingSessionRecoveryFailure>
  get copyWith =>
      _$BookingSessionRecoveryFailureCopyWithImpl<
        BookingSessionRecoveryFailure
      >(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is BookingSessionRecoveryFailure &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.bookingReference, bookingReference) ||
                other.bookingReference == bookingReference) &&
            (identical(other.message, message) || other.message == message));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, sessionId, bookingReference, message);
  }

  @override
  String toString() {
    return 'BookingState.sessionRecoveryFailure(sessionId: $sessionId, bookingReference: $bookingReference, message: $message)';
  }
}

/// @nodoc
abstract mixin class $BookingSessionRecoveryFailureCopyWith<$Res>
    implements $BookingStateCopyWith<$Res> {
  factory $BookingSessionRecoveryFailureCopyWith(
    BookingSessionRecoveryFailure value,
    $Res Function(BookingSessionRecoveryFailure) _then,
  ) = _$BookingSessionRecoveryFailureCopyWithImpl;
  @useResult
  $Res call({String sessionId, String bookingReference, String message});
}

/// @nodoc
class _$BookingSessionRecoveryFailureCopyWithImpl<$Res>
    implements $BookingSessionRecoveryFailureCopyWith<$Res> {
  _$BookingSessionRecoveryFailureCopyWithImpl(this._self, this._then);

  final BookingSessionRecoveryFailure _self;
  final $Res Function(BookingSessionRecoveryFailure) _then;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? sessionId = null,
    Object? bookingReference = null,
    Object? message = null,
  }) {
    return _then(
      BookingSessionRecoveryFailure(
        sessionId: null == sessionId
            ? _self.sessionId
            : sessionId // ignore: cast_nullable_to_non_nullable
                  as String,
        bookingReference: null == bookingReference
            ? _self.bookingReference
            : bookingReference // ignore: cast_nullable_to_non_nullable
                  as String,
        message: null == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class BookingRideRecovered implements BookingState {
  const BookingRideRecovered({
    required this.sessionId,
    required this.rideId,
    this.bookingReference = '',
  });

  final String sessionId;
  final String rideId;
  @JsonKey()
  final String bookingReference;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $BookingRideRecoveredCopyWith<BookingRideRecovered> get copyWith =>
      _$BookingRideRecoveredCopyWithImpl<BookingRideRecovered>(
        this,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is BookingRideRecovered &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.rideId, rideId) || other.rideId == rideId) &&
            (identical(other.bookingReference, bookingReference) ||
                other.bookingReference == bookingReference));
  }

  @override
  int get hashCode {
    return Object.hash(runtimeType, sessionId, rideId, bookingReference);
  }

  @override
  String toString() {
    return 'BookingState.rideRecovered(sessionId: $sessionId, rideId: $rideId, bookingReference: $bookingReference)';
  }
}

/// @nodoc
abstract mixin class $BookingRideRecoveredCopyWith<$Res>
    implements $BookingStateCopyWith<$Res> {
  factory $BookingRideRecoveredCopyWith(
    BookingRideRecovered value,
    $Res Function(BookingRideRecovered) _then,
  ) = _$BookingRideRecoveredCopyWithImpl;
  @useResult
  $Res call({String sessionId, String rideId, String bookingReference});
}

/// @nodoc
class _$BookingRideRecoveredCopyWithImpl<$Res>
    implements $BookingRideRecoveredCopyWith<$Res> {
  _$BookingRideRecoveredCopyWithImpl(this._self, this._then);

  final BookingRideRecovered _self;
  final $Res Function(BookingRideRecovered) _then;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? sessionId = null,
    Object? rideId = null,
    Object? bookingReference = null,
  }) {
    return _then(
      BookingRideRecovered(
        sessionId: null == sessionId
            ? _self.sessionId
            : sessionId // ignore: cast_nullable_to_non_nullable
                  as String,
        rideId: null == rideId
            ? _self.rideId
            : rideId // ignore: cast_nullable_to_non_nullable
                  as String,
        bookingReference: null == bookingReference
            ? _self.bookingReference
            : bookingReference // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc

class BookingCanceled implements BookingState {
  const BookingCanceled();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType && other is BookingCanceled);
  }

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() {
    return 'BookingState.canceled()';
  }
}

/// @nodoc

class BookingFailure implements BookingState {
  const BookingFailure(
    this.message, {
    this.isNoDriverFound = false,
    this.isDriverDeclined = false,
    this.isRequestExpired = false,
    this.sessionId,
    this.bookingReference = '',
  });

  final String message;
  @JsonKey()
  final bool isNoDriverFound;
  @JsonKey()
  final bool isDriverDeclined;
  @JsonKey()
  final bool isRequestExpired;
  final String? sessionId;
  @JsonKey()
  final String bookingReference;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $BookingFailureCopyWith<BookingFailure> get copyWith =>
      _$BookingFailureCopyWithImpl<BookingFailure>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is BookingFailure &&
            (identical(other.message, message) || other.message == message) &&
            (identical(other.isNoDriverFound, isNoDriverFound) ||
                other.isNoDriverFound == isNoDriverFound) &&
            (identical(other.isDriverDeclined, isDriverDeclined) ||
                other.isDriverDeclined == isDriverDeclined) &&
            (identical(other.isRequestExpired, isRequestExpired) ||
                other.isRequestExpired == isRequestExpired) &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.bookingReference, bookingReference) ||
                other.bookingReference == bookingReference));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      message,
      isNoDriverFound,
      isDriverDeclined,
      isRequestExpired,
      sessionId,
      bookingReference,
    );
  }

  @override
  String toString() {
    return 'BookingState.failure(message: $message, isNoDriverFound: $isNoDriverFound, isDriverDeclined: $isDriverDeclined, isRequestExpired: $isRequestExpired, sessionId: $sessionId, bookingReference: $bookingReference)';
  }
}

/// @nodoc
abstract mixin class $BookingFailureCopyWith<$Res>
    implements $BookingStateCopyWith<$Res> {
  factory $BookingFailureCopyWith(
    BookingFailure value,
    $Res Function(BookingFailure) _then,
  ) = _$BookingFailureCopyWithImpl;
  @useResult
  $Res call({
    String message,
    bool isNoDriverFound,
    bool isDriverDeclined,
    bool isRequestExpired,
    String? sessionId,
    String bookingReference,
  });
}

/// @nodoc
class _$BookingFailureCopyWithImpl<$Res>
    implements $BookingFailureCopyWith<$Res> {
  _$BookingFailureCopyWithImpl(this._self, this._then);

  final BookingFailure _self;
  final $Res Function(BookingFailure) _then;

  /// Create a copy of BookingState
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  $Res call({
    Object? message = null,
    Object? isNoDriverFound = null,
    Object? isDriverDeclined = null,
    Object? isRequestExpired = null,
    Object? sessionId = freezed,
    Object? bookingReference = null,
  }) {
    return _then(
      BookingFailure(
        null == message
            ? _self.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
        isNoDriverFound: null == isNoDriverFound
            ? _self.isNoDriverFound
            : isNoDriverFound // ignore: cast_nullable_to_non_nullable
                  as bool,
        isDriverDeclined: null == isDriverDeclined
            ? _self.isDriverDeclined
            : isDriverDeclined // ignore: cast_nullable_to_non_nullable
                  as bool,
        isRequestExpired: null == isRequestExpired
            ? _self.isRequestExpired
            : isRequestExpired // ignore: cast_nullable_to_non_nullable
                  as bool,
        sessionId: freezed == sessionId
            ? _self.sessionId
            : sessionId // ignore: cast_nullable_to_non_nullable
                  as String?,
        bookingReference: null == bookingReference
            ? _self.bookingReference
            : bookingReference // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
mixin _$ActiveDriverSearch {
  BidSessionTrip get trip;
  double get pickupLat;
  double get pickupLng;
  double? get distanceKm;
  double? get durationMinutes;

  /// Create a copy of ActiveDriverSearch
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ActiveDriverSearchCopyWith<ActiveDriverSearch> get copyWith =>
      _$ActiveDriverSearchCopyWithImpl<ActiveDriverSearch>(
        this as ActiveDriverSearch,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as ActiveDriverSearch;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ActiveDriverSearch &&
            (identical(other.trip, _this.trip) || other.trip == _this.trip) &&
            (identical(other.pickupLat, _this.pickupLat) ||
                other.pickupLat == _this.pickupLat) &&
            (identical(other.pickupLng, _this.pickupLng) ||
                other.pickupLng == _this.pickupLng) &&
            (identical(other.distanceKm, _this.distanceKm) ||
                other.distanceKm == _this.distanceKm) &&
            (identical(other.durationMinutes, _this.durationMinutes) ||
                other.durationMinutes == _this.durationMinutes));
  }

  @override
  int get hashCode {
    final _this = this as ActiveDriverSearch;
    return Object.hash(
      runtimeType,
      _this.trip,
      _this.pickupLat,
      _this.pickupLng,
      _this.distanceKm,
      _this.durationMinutes,
    );
  }

  @override
  String toString() {
    final _this = this as ActiveDriverSearch;
    return 'ActiveDriverSearch(trip: ${_this.trip}, pickupLat: ${_this.pickupLat}, pickupLng: ${_this.pickupLng}, distanceKm: ${_this.distanceKm}, durationMinutes: ${_this.durationMinutes})';
  }
}

/// @nodoc
abstract mixin class $ActiveDriverSearchCopyWith<$Res> {
  factory $ActiveDriverSearchCopyWith(
    ActiveDriverSearch value,
    $Res Function(ActiveDriverSearch) _then,
  ) = _$ActiveDriverSearchCopyWithImpl;
  @useResult
  $Res call({
    BidSessionTrip trip,
    double pickupLat,
    double pickupLng,
    double? distanceKm,
    double? durationMinutes,
  });

  $BidSessionTripCopyWith<$Res> get trip;
}

/// @nodoc
class _$ActiveDriverSearchCopyWithImpl<$Res>
    implements $ActiveDriverSearchCopyWith<$Res> {
  _$ActiveDriverSearchCopyWithImpl(this._self, this._then);

  final ActiveDriverSearch _self;
  final $Res Function(ActiveDriverSearch) _then;

  /// Create a copy of ActiveDriverSearch
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? trip = null,
    Object? pickupLat = null,
    Object? pickupLng = null,
    Object? distanceKm = freezed,
    Object? durationMinutes = freezed,
  }) {
    return _then(
      ActiveDriverSearch(
        trip: null == trip
            ? _self.trip
            : trip // ignore: cast_nullable_to_non_nullable
                  as BidSessionTrip,
        pickupLat: null == pickupLat
            ? _self.pickupLat
            : pickupLat // ignore: cast_nullable_to_non_nullable
                  as double,
        pickupLng: null == pickupLng
            ? _self.pickupLng
            : pickupLng // ignore: cast_nullable_to_non_nullable
                  as double,
        distanceKm: freezed == distanceKm
            ? _self.distanceKm
            : distanceKm // ignore: cast_nullable_to_non_nullable
                  as double?,
        durationMinutes: freezed == durationMinutes
            ? _self.durationMinutes
            : durationMinutes // ignore: cast_nullable_to_non_nullable
                  as double?,
      ),
    );
  }

  /// Create a copy of ActiveDriverSearch
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $BidSessionTripCopyWith<$Res> get trip {
    return $BidSessionTripCopyWith<$Res>(_self.trip, (value) {
      return _then(_self.copyWith(trip: value));
    });
  }
}

/// @nodoc

class _ActiveDriverSearch implements ActiveDriverSearch {
  const _ActiveDriverSearch({
    required this.trip,
    required this.pickupLat,
    required this.pickupLng,
    this.distanceKm,
    this.durationMinutes,
  });

  @override
  final BidSessionTrip trip;
  @override
  final double pickupLat;
  @override
  final double pickupLng;
  @override
  final double? distanceKm;
  @override
  final double? durationMinutes;

  /// Create a copy of ActiveDriverSearch
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ActiveDriverSearchCopyWith<_ActiveDriverSearch> get copyWith =>
      __$ActiveDriverSearchCopyWithImpl<_ActiveDriverSearch>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ActiveDriverSearch &&
            (identical(other.trip, trip) || other.trip == trip) &&
            (identical(other.pickupLat, pickupLat) ||
                other.pickupLat == pickupLat) &&
            (identical(other.pickupLng, pickupLng) ||
                other.pickupLng == pickupLng) &&
            (identical(other.distanceKm, distanceKm) ||
                other.distanceKm == distanceKm) &&
            (identical(other.durationMinutes, durationMinutes) ||
                other.durationMinutes == durationMinutes));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      trip,
      pickupLat,
      pickupLng,
      distanceKm,
      durationMinutes,
    );
  }

  @override
  String toString() {
    return 'ActiveDriverSearch(trip: $trip, pickupLat: $pickupLat, pickupLng: $pickupLng, distanceKm: $distanceKm, durationMinutes: $durationMinutes)';
  }
}

/// @nodoc
abstract mixin class _$ActiveDriverSearchCopyWith<$Res>
    implements $ActiveDriverSearchCopyWith<$Res> {
  factory _$ActiveDriverSearchCopyWith(
    _ActiveDriverSearch value,
    $Res Function(_ActiveDriverSearch) _then,
  ) = __$ActiveDriverSearchCopyWithImpl;
  @override
  @useResult
  $Res call({
    BidSessionTrip trip,
    double pickupLat,
    double pickupLng,
    double? distanceKm,
    double? durationMinutes,
  });

  @override
  $BidSessionTripCopyWith<$Res> get trip;
}

/// @nodoc
class __$ActiveDriverSearchCopyWithImpl<$Res>
    implements _$ActiveDriverSearchCopyWith<$Res> {
  __$ActiveDriverSearchCopyWithImpl(this._self, this._then);

  final _ActiveDriverSearch _self;
  final $Res Function(_ActiveDriverSearch) _then;

  /// Create a copy of ActiveDriverSearch
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? trip = null,
    Object? pickupLat = null,
    Object? pickupLng = null,
    Object? distanceKm = freezed,
    Object? durationMinutes = freezed,
  }) {
    return _then(
      _ActiveDriverSearch(
        trip: null == trip
            ? _self.trip
            : trip // ignore: cast_nullable_to_non_nullable
                  as BidSessionTrip,
        pickupLat: null == pickupLat
            ? _self.pickupLat
            : pickupLat // ignore: cast_nullable_to_non_nullable
                  as double,
        pickupLng: null == pickupLng
            ? _self.pickupLng
            : pickupLng // ignore: cast_nullable_to_non_nullable
                  as double,
        distanceKm: freezed == distanceKm
            ? _self.distanceKm
            : distanceKm // ignore: cast_nullable_to_non_nullable
                  as double?,
        durationMinutes: freezed == durationMinutes
            ? _self.durationMinutes
            : durationMinutes // ignore: cast_nullable_to_non_nullable
                  as double?,
      ),
    );
  }

  /// Create a copy of ActiveDriverSearch
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $BidSessionTripCopyWith<$Res> get trip {
    return $BidSessionTripCopyWith<$Res>(_self.trip, (value) {
      return _then(_self.copyWith(trip: value));
    });
  }
}

/// @nodoc
mixin _$DriverMatchResult {
  String get driverId;
  String get driverName;
  String get vehicleType;
  String get plateNumber;
  double get proposedFare;
  String? get driverRating;

  /// Create a copy of DriverMatchResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $DriverMatchResultCopyWith<DriverMatchResult> get copyWith =>
      _$DriverMatchResultCopyWithImpl<DriverMatchResult>(
        this as DriverMatchResult,
        _$identity,
      );

  @override
  bool operator ==(Object other) {
    final _this = this as DriverMatchResult;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is DriverMatchResult &&
            (identical(other.driverId, _this.driverId) ||
                other.driverId == _this.driverId) &&
            (identical(other.driverName, _this.driverName) ||
                other.driverName == _this.driverName) &&
            (identical(other.vehicleType, _this.vehicleType) ||
                other.vehicleType == _this.vehicleType) &&
            (identical(other.plateNumber, _this.plateNumber) ||
                other.plateNumber == _this.plateNumber) &&
            (identical(other.proposedFare, _this.proposedFare) ||
                other.proposedFare == _this.proposedFare) &&
            (identical(other.driverRating, _this.driverRating) ||
                other.driverRating == _this.driverRating));
  }

  @override
  int get hashCode {
    final _this = this as DriverMatchResult;
    return Object.hash(
      runtimeType,
      _this.driverId,
      _this.driverName,
      _this.vehicleType,
      _this.plateNumber,
      _this.proposedFare,
      _this.driverRating,
    );
  }

  @override
  String toString() {
    final _this = this as DriverMatchResult;
    return 'DriverMatchResult(driverId: ${_this.driverId}, driverName: ${_this.driverName}, vehicleType: ${_this.vehicleType}, plateNumber: ${_this.plateNumber}, proposedFare: ${_this.proposedFare}, driverRating: ${_this.driverRating})';
  }
}

/// @nodoc
abstract mixin class $DriverMatchResultCopyWith<$Res> {
  factory $DriverMatchResultCopyWith(
    DriverMatchResult value,
    $Res Function(DriverMatchResult) _then,
  ) = _$DriverMatchResultCopyWithImpl;
  @useResult
  $Res call({
    String driverId,
    String driverName,
    String vehicleType,
    String plateNumber,
    double proposedFare,
    String? driverRating,
  });
}

/// @nodoc
class _$DriverMatchResultCopyWithImpl<$Res>
    implements $DriverMatchResultCopyWith<$Res> {
  _$DriverMatchResultCopyWithImpl(this._self, this._then);

  final DriverMatchResult _self;
  final $Res Function(DriverMatchResult) _then;

  /// Create a copy of DriverMatchResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? driverId = null,
    Object? driverName = null,
    Object? vehicleType = null,
    Object? plateNumber = null,
    Object? proposedFare = null,
    Object? driverRating = freezed,
  }) {
    return _then(
      DriverMatchResult(
        driverId: null == driverId
            ? _self.driverId
            : driverId // ignore: cast_nullable_to_non_nullable
                  as String,
        driverName: null == driverName
            ? _self.driverName
            : driverName // ignore: cast_nullable_to_non_nullable
                  as String,
        vehicleType: null == vehicleType
            ? _self.vehicleType
            : vehicleType // ignore: cast_nullable_to_non_nullable
                  as String,
        plateNumber: null == plateNumber
            ? _self.plateNumber
            : plateNumber // ignore: cast_nullable_to_non_nullable
                  as String,
        proposedFare: null == proposedFare
            ? _self.proposedFare
            : proposedFare // ignore: cast_nullable_to_non_nullable
                  as double,
        driverRating: freezed == driverRating
            ? _self.driverRating
            : driverRating // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc

class _DriverMatchResult implements DriverMatchResult {
  const _DriverMatchResult({
    required this.driverId,
    required this.driverName,
    required this.vehicleType,
    required this.plateNumber,
    required this.proposedFare,
    this.driverRating,
  });

  @override
  final String driverId;
  @override
  final String driverName;
  @override
  final String vehicleType;
  @override
  final String plateNumber;
  @override
  final double proposedFare;
  @override
  final String? driverRating;

  /// Create a copy of DriverMatchResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$DriverMatchResultCopyWith<_DriverMatchResult> get copyWith =>
      __$DriverMatchResultCopyWithImpl<_DriverMatchResult>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _DriverMatchResult &&
            (identical(other.driverId, driverId) ||
                other.driverId == driverId) &&
            (identical(other.driverName, driverName) ||
                other.driverName == driverName) &&
            (identical(other.vehicleType, vehicleType) ||
                other.vehicleType == vehicleType) &&
            (identical(other.plateNumber, plateNumber) ||
                other.plateNumber == plateNumber) &&
            (identical(other.proposedFare, proposedFare) ||
                other.proposedFare == proposedFare) &&
            (identical(other.driverRating, driverRating) ||
                other.driverRating == driverRating));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      driverId,
      driverName,
      vehicleType,
      plateNumber,
      proposedFare,
      driverRating,
    );
  }

  @override
  String toString() {
    return 'DriverMatchResult(driverId: $driverId, driverName: $driverName, vehicleType: $vehicleType, plateNumber: $plateNumber, proposedFare: $proposedFare, driverRating: $driverRating)';
  }
}

/// @nodoc
abstract mixin class _$DriverMatchResultCopyWith<$Res>
    implements $DriverMatchResultCopyWith<$Res> {
  factory _$DriverMatchResultCopyWith(
    _DriverMatchResult value,
    $Res Function(_DriverMatchResult) _then,
  ) = __$DriverMatchResultCopyWithImpl;
  @override
  @useResult
  $Res call({
    String driverId,
    String driverName,
    String vehicleType,
    String plateNumber,
    double proposedFare,
    String? driverRating,
  });
}

/// @nodoc
class __$DriverMatchResultCopyWithImpl<$Res>
    implements _$DriverMatchResultCopyWith<$Res> {
  __$DriverMatchResultCopyWithImpl(this._self, this._then);

  final _DriverMatchResult _self;
  final $Res Function(_DriverMatchResult) _then;

  /// Create a copy of DriverMatchResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? driverId = null,
    Object? driverName = null,
    Object? vehicleType = null,
    Object? plateNumber = null,
    Object? proposedFare = null,
    Object? driverRating = freezed,
  }) {
    return _then(
      _DriverMatchResult(
        driverId: null == driverId
            ? _self.driverId
            : driverId // ignore: cast_nullable_to_non_nullable
                  as String,
        driverName: null == driverName
            ? _self.driverName
            : driverName // ignore: cast_nullable_to_non_nullable
                  as String,
        vehicleType: null == vehicleType
            ? _self.vehicleType
            : vehicleType // ignore: cast_nullable_to_non_nullable
                  as String,
        plateNumber: null == plateNumber
            ? _self.plateNumber
            : plateNumber // ignore: cast_nullable_to_non_nullable
                  as String,
        proposedFare: null == proposedFare
            ? _self.proposedFare
            : proposedFare // ignore: cast_nullable_to_non_nullable
                  as double,
        driverRating: freezed == driverRating
            ? _self.driverRating
            : driverRating // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}
