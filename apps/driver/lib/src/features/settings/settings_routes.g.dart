// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [$driverChangePasswordRoute];

RouteBase get $driverChangePasswordRoute => GoRouteData.$route(
  path: '/driver/account/settings/security/password',
  name: 'DriverChangePassword',
  hasOverriddenOnExit: false,
  factory: $DriverChangePasswordRoute._fromState,
);

mixin $DriverChangePasswordRoute on GoRouteData {
  static DriverChangePasswordRoute _fromState(GoRouterState state) =>
      const DriverChangePasswordRoute();

  @override
  String get location =>
      GoRouteData.$location('/driver/account/settings/security/password');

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
