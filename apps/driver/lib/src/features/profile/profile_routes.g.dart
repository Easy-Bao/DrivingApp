// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: unnecessary_cast

part of 'profile_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [
  $driverPersonalDetailsRoute,
  $driverVehicleInformationRoute,
  $driverDocumentsRoute,
];

RouteBase get $driverPersonalDetailsRoute => GoRouteData.$route(
  path: '/driver/account/personal-details',
  name: 'DriverPersonalDetails',
  hasOverriddenOnExit: false,
  factory: $DriverPersonalDetailsRoute._fromState,
);

mixin $DriverPersonalDetailsRoute on GoRouteData {
  static DriverPersonalDetailsRoute _fromState(GoRouterState state) =>
      const DriverPersonalDetailsRoute();

  @override
  String get location =>
      GoRouteData.$location('/driver/account/personal-details');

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

RouteBase get $driverVehicleInformationRoute => GoRouteData.$route(
  path: '/driver/account/vehicle-information',
  name: 'DriverVehicleInformation',
  hasOverriddenOnExit: false,
  factory: $DriverVehicleInformationRoute._fromState,
);

mixin $DriverVehicleInformationRoute on GoRouteData {
  static DriverVehicleInformationRoute _fromState(GoRouterState state) =>
      const DriverVehicleInformationRoute();

  @override
  String get location =>
      GoRouteData.$location('/driver/account/vehicle-information');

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

RouteBase get $driverDocumentsRoute => GoRouteData.$route(
  path: '/driver/account/documents',
  name: 'DriverDocuments',
  hasOverriddenOnExit: false,
  factory: $DriverDocumentsRoute._fromState,
);

mixin $DriverDocumentsRoute on GoRouteData {
  static DriverDocumentsRoute _fromState(GoRouterState state) =>
      const DriverDocumentsRoute();

  @override
  String get location => GoRouteData.$location('/driver/account/documents');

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
