// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'booking_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [
  $searchDestinationRoute,
  $destinationMapRoute,
  $mapPinRoute,
  $rideSelectionRoute,
  $findingDriverRoute,
];

RouteBase get $searchDestinationRoute => GoRouteData.$route(
  path: '/passenger/home/search',
  name: 'SearchDestination',
  hasOverriddenOnExit: false,
  factory: $SearchDestinationRoute._fromState,
);

mixin $SearchDestinationRoute on GoRouteData {
  static SearchDestinationRoute _fromState(GoRouterState state) =>
      SearchDestinationRoute(
        pickupAddress: state.uri.queryParameters['pickupAddress'],
        autofocusSearch:
            (state.uri.queryParameters['focus'] == null
                ? null
                : decodeQueryFlag(state.uri.queryParameters['focus']!)) ??
            false,
        returnToMapPin:
            (state.uri.queryParameters['returnToMapPin'] == null
                ? null
                : decodeQueryFlag(
                    state.uri.queryParameters['returnToMapPin']!,
                  )) ??
            false,
        $extra: state.extra as DestinationSearchMapRetention?,
      );

  SearchDestinationRoute get _self => this as SearchDestinationRoute;

  @override
  String get location => GoRouteData.$location(
    '/passenger/home/search',
    queryParams: {
      if (_self.pickupAddress != null) 'pickupAddress': _self.pickupAddress,
      if (compareQueryFlag(_self.autofocusSearch, false))
        'focus': encodeQueryFlag(_self.autofocusSearch),
      if (compareQueryFlag(_self.returnToMapPin, false))
        'returnToMapPin': encodeQueryFlag(_self.returnToMapPin),
    },
  );

  @override
  void go(BuildContext context) => context.go(location, extra: _self.$extra);

  @override
  Future<T?> push<T>(BuildContext context) =>
      context.push<T>(location, extra: _self.$extra);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location, extra: _self.$extra);

  @override
  void replace(BuildContext context) =>
      context.replace(location, extra: _self.$extra);
}

RouteBase get $destinationMapRoute => GoRouteData.$route(
  path: '/passenger/home/activity-detail',
  name: 'DestinationMap',
  hasOverriddenOnExit: false,
  factory: $DestinationMapRoute._fromState,
);

mixin $DestinationMapRoute on GoRouteData {
  static DestinationMapRoute _fromState(
    GoRouterState state,
  ) => DestinationMapRoute(
    lat: _$convertMapValue('lat', state.uri.queryParameters, double.tryParse),
    lng: _$convertMapValue('lng', state.uri.queryParameters, double.tryParse),
    title: state.uri.queryParameters['title'],
    subtitle: state.uri.queryParameters['subtitle'],
  );

  DestinationMapRoute get _self => this as DestinationMapRoute;

  @override
  String get location => GoRouteData.$location(
    '/passenger/home/activity-detail',
    queryParams: {
      if (_self.lat != null) 'lat': _self.lat!.toString(),
      if (_self.lng != null) 'lng': _self.lng!.toString(),
      if (_self.title != null) 'title': _self.title,
      if (_self.subtitle != null) 'subtitle': _self.subtitle,
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

T? _$convertMapValue<T>(
  String key,
  Map<String, String> map,
  T? Function(String) converter,
) {
  final value = map[key];
  return value == null ? null : converter(value);
}

RouteBase get $mapPinRoute => GoRouteData.$route(
  path: '/passenger/home/map-pin',
  name: 'MapPin',
  hasOverriddenOnExit: false,
  factory: $MapPinRoute._fromState,
);

mixin $MapPinRoute on GoRouteData {
  static MapPinRoute _fromState(GoRouterState state) => MapPinRoute(
    savedPlace:
        (state.uri.queryParameters['savedPlace'] == null
            ? null
            : decodeQueryFlag(state.uri.queryParameters['savedPlace']!)) ??
        false,
    destination:
        (state.uri.queryParameters['destination'] == null
            ? null
            : decodeQueryFlag(state.uri.queryParameters['destination']!)) ??
        false,
  );

  MapPinRoute get _self => this as MapPinRoute;

  @override
  String get location => GoRouteData.$location(
    '/passenger/home/map-pin',
    queryParams: {
      if (compareQueryFlag(_self.savedPlace, false))
        'savedPlace': encodeQueryFlag(_self.savedPlace),
      if (compareQueryFlag(_self.destination, false))
        'destination': encodeQueryFlag(_self.destination),
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $rideSelectionRoute => GoRouteData.$route(
  path: '/passenger/home/ride-selection',
  name: 'RideSelection',
  hasOverriddenOnExit: false,
  factory: $RideSelectionRoute._fromState,
);

mixin $RideSelectionRoute on GoRouteData {
  static RideSelectionRoute _fromState(GoRouterState state) =>
      RideSelectionRoute(
        pickupAddress: state.uri.queryParameters['pickupAddress'],
        pickupLat: _$convertMapValue(
          'pickupLat',
          state.uri.queryParameters,
          double.tryParse,
        ),
        pickupLng: _$convertMapValue(
          'pickupLng',
          state.uri.queryParameters,
          double.tryParse,
        ),
        destinationId: state.uri.queryParameters['destinationId'],
        destinationName: state.uri.queryParameters['destinationName'],
        destinationAddress: state.uri.queryParameters['destinationAddress'],
        destinationLat: _$convertMapValue(
          'destinationLat',
          state.uri.queryParameters,
          double.tryParse,
        ),
        destinationLng: _$convertMapValue(
          'destinationLng',
          state.uri.queryParameters,
          double.tryParse,
        ),
        distance: state.uri.queryParameters['distance'],
        duration: state.uri.queryParameters['duration'],
        distanceKm: _$convertMapValue(
          'distanceKm',
          state.uri.queryParameters,
          double.tryParse,
        ),
        tipAmount: _$convertMapValue(
          'tipAmount',
          state.uri.queryParameters,
          int.tryParse,
        ),
        notes: state.uri.queryParameters['notes'],
        $extra: state.extra as RideSelectionRouteExtra?,
      );

  RideSelectionRoute get _self => this as RideSelectionRoute;

  @override
  String get location => GoRouteData.$location(
    '/passenger/home/ride-selection',
    queryParams: {
      if (_self.pickupAddress != null) 'pickupAddress': _self.pickupAddress,
      if (_self.pickupLat != null) 'pickupLat': _self.pickupLat!.toString(),
      if (_self.pickupLng != null) 'pickupLng': _self.pickupLng!.toString(),
      if (_self.destinationId != null) 'destinationId': _self.destinationId,
      if (_self.destinationName != null)
        'destinationName': _self.destinationName,
      if (_self.destinationAddress != null)
        'destinationAddress': _self.destinationAddress,
      if (_self.destinationLat != null)
        'destinationLat': _self.destinationLat!.toString(),
      if (_self.destinationLng != null)
        'destinationLng': _self.destinationLng!.toString(),
      if (_self.distance != null) 'distance': _self.distance,
      if (_self.duration != null) 'duration': _self.duration,
      if (_self.distanceKm != null) 'distanceKm': _self.distanceKm!.toString(),
      if (_self.tipAmount != null) 'tipAmount': _self.tipAmount!.toString(),
      if (_self.notes != null) 'notes': _self.notes,
    },
  );

  @override
  void go(BuildContext context) => context.go(location, extra: _self.$extra);

  @override
  Future<T?> push<T>(BuildContext context) =>
      context.push<T>(location, extra: _self.$extra);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location, extra: _self.$extra);

  @override
  void replace(BuildContext context) =>
      context.replace(location, extra: _self.$extra);
}

RouteBase get $findingDriverRoute => GoRouteData.$route(
  path: '/passenger/home/finding-driver',
  name: 'FindingDriver',
  hasOverriddenOnExit: false,
  factory: $FindingDriverRoute._fromState,
);

mixin $FindingDriverRoute on GoRouteData {
  static FindingDriverRoute _fromState(GoRouterState state) =>
      FindingDriverRoute($extra: state.extra as FindingDriverRouteExtra?);

  FindingDriverRoute get _self => this as FindingDriverRoute;

  @override
  String get location =>
      GoRouteData.$location('/passenger/home/finding-driver');

  @override
  void go(BuildContext context) => context.go(location, extra: _self.$extra);

  @override
  Future<T?> push<T>(BuildContext context) =>
      context.push<T>(location, extra: _self.$extra);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location, extra: _self.$extra);

  @override
  void replace(BuildContext context) =>
      context.replace(location, extra: _self.$extra);
}
