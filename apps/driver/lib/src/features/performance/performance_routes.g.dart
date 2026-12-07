// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: unnecessary_cast

part of 'performance_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [$driverPerformanceRoute];

RouteBase get $driverPerformanceRoute => GoRouteData.$route(
  path: '/driver/account/performance',
  name: 'DriverPerformance',
  hasOverriddenOnExit: false,
  factory: $DriverPerformanceRoute._fromState,
);

mixin $DriverPerformanceRoute on GoRouteData {
  static DriverPerformanceRoute _fromState(GoRouterState state) =>
      const DriverPerformanceRoute();

  @override
  String get location => GoRouteData.$location('/driver/account/performance');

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
