// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: unnecessary_cast

part of 'notifications_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [$driverNotificationsRoute];

RouteBase get $driverNotificationsRoute => GoRouteData.$route(
  path: '/driver/account/notifications',
  name: 'DriverNotifications',
  hasOverriddenOnExit: false,
  factory: $DriverNotificationsRoute._fromState,
);

mixin $DriverNotificationsRoute on GoRouteData {
  static DriverNotificationsRoute _fromState(GoRouterState state) =>
      const DriverNotificationsRoute();

  @override
  String get location => GoRouteData.$location('/driver/account/notifications');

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
