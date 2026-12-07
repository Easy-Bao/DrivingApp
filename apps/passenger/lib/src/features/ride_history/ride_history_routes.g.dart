// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: unnecessary_cast

part of 'ride_history_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [
  $rideDetailsRoute,
  $passengerRatingRoute,
  $tripCompletionRoute,
];

RouteBase get $rideDetailsRoute => GoRouteData.$route(
  path: '/passenger/activity/viewDetails',
  name: 'RideDetails',
  hasOverriddenOnExit: false,
  factory: $RideDetailsRoute._fromState,
);

mixin $RideDetailsRoute on GoRouteData {
  static RideDetailsRoute _fromState(GoRouterState state) =>
      RideDetailsRoute($extra: state.extra as Object?);

  RideDetailsRoute get _self => this as RideDetailsRoute;

  @override
  String get location =>
      GoRouteData.$location('/passenger/activity/viewDetails');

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

RouteBase get $passengerRatingRoute => GoRouteData.$route(
  path: '/passenger/activity/rating',
  name: 'PassengerRating',
  hasOverriddenOnExit: false,
  factory: $PassengerRatingRoute._fromState,
);

mixin $PassengerRatingRoute on GoRouteData {
  static PassengerRatingRoute _fromState(GoRouterState state) =>
      PassengerRatingRoute(rideId: state.uri.queryParameters['rideId']);

  PassengerRatingRoute get _self => this as PassengerRatingRoute;

  @override
  String get location => GoRouteData.$location(
    '/passenger/activity/rating',
    queryParams: {if (_self.rideId != null) 'rideId': _self.rideId},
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

RouteBase get $tripCompletionRoute => GoRouteData.$route(
  path: '/passenger/activity/payment',
  name: 'TripCompletion',
  hasOverriddenOnExit: false,
  factory: $TripCompletionRoute._fromState,
);

mixin $TripCompletionRoute on GoRouteData {
  static TripCompletionRoute _fromState(GoRouterState state) =>
      TripCompletionRoute($extra: state.extra as Object?);

  TripCompletionRoute get _self => this as TripCompletionRoute;

  @override
  String get location => GoRouteData.$location('/passenger/activity/payment');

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
