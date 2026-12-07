// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'active_ride_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [$trackDriverRoute];

RouteBase get $trackDriverRoute => GoRouteData.$route(
  path: '/passenger/activity/trackDriver',
  name: 'ActivityTrackDriver',
  hasOverriddenOnExit: false,
  factory: $TrackDriverRoute._fromState,
);

mixin $TrackDriverRoute on GoRouteData {
  static TrackDriverRoute _fromState(GoRouterState state) =>
      TrackDriverRoute($extra: state.extra as TrackDriverRouteExtra?);

  TrackDriverRoute get _self => this as TrackDriverRoute;

  @override
  String get location =>
      GoRouteData.$location('/passenger/activity/trackDriver');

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
