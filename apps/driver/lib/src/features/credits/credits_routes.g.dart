// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'credits_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [$driverCreditsRoute];

RouteBase get $driverCreditsRoute => GoRouteData.$route(
  path: '/driver/account/credits',
  name: 'DriverCredits',
  hasOverriddenOnExit: false,
  factory: $DriverCreditsRoute._fromState,
);

mixin $DriverCreditsRoute on GoRouteData {
  static DriverCreditsRoute _fromState(GoRouterState state) =>
      const DriverCreditsRoute();

  @override
  String get location => GoRouteData.$location('/driver/account/credits');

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
