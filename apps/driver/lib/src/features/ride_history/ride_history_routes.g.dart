// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: unnecessary_cast

part of 'ride_history_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [$tripDetailRoute];

RouteBase get $tripDetailRoute => GoRouteData.$route(
  path: '/driver/trips/:rideId',
  name: 'TripDetail',
  hasOverriddenOnExit: false,
  factory: $TripDetailRoute._fromState,
);

mixin $TripDetailRoute on GoRouteData {
  static TripDetailRoute _fromState(GoRouterState state) => TripDetailRoute(
    rideId: state.pathParameters['rideId']!,
    $extra: state.extra as Object?,
  );

  TripDetailRoute get _self => this as TripDetailRoute;

  @override
  String get location => GoRouteData.$location(
    '/driver/trips/${Uri.encodeComponent(_self.rideId)}',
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
