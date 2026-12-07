// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: unnecessary_cast

part of 'profile_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [$profileInfoRoute];

RouteBase get $profileInfoRoute => GoRouteData.$route(
  path: '/passenger/account/profile-info',
  name: 'ProfileInfo',
  hasOverriddenOnExit: false,
  factory: $ProfileInfoRoute._fromState,
);

mixin $ProfileInfoRoute on GoRouteData {
  static ProfileInfoRoute _fromState(GoRouterState state) =>
      const ProfileInfoRoute();

  @override
  String get location =>
      GoRouteData.$location('/passenger/account/profile-info');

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
