// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: unnecessary_cast

part of 'active_ride_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [$driverTripRoute];

RouteBase get $driverTripRoute => GoRouteData.$route(
  path: '/driver/ride/trip',
  name: 'DriverTrip',
  hasOverriddenOnExit: false,
  factory: $DriverTripRoute._fromState,
);

mixin $DriverTripRoute on GoRouteData {
  static DriverTripRoute _fromState(GoRouterState state) =>
      DriverTripRoute($extra: state.extra as Object?);

  DriverTripRoute get _self => this as DriverTripRoute;

  @override
  String get location => GoRouteData.$location('/driver/ride/trip');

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
