// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: unnecessary_cast

part of 'settings_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [
  $driverTermsOfServiceRoute,
  $driverPrivacyPolicyRoute,
  $driverHelpAndSupportRoute,
  $driverChangePasswordRoute,
  $driverDeleteAccountRoute,
];

RouteBase get $driverTermsOfServiceRoute => GoRouteData.$route(
  path: '/driver/account/settings/terms',
  name: 'DriverTermsOfService',
  hasOverriddenOnExit: false,
  factory: $DriverTermsOfServiceRoute._fromState,
);

mixin $DriverTermsOfServiceRoute on GoRouteData {
  static DriverTermsOfServiceRoute _fromState(GoRouterState state) =>
      const DriverTermsOfServiceRoute();

  @override
  String get location =>
      GoRouteData.$location('/driver/account/settings/terms');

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

RouteBase get $driverPrivacyPolicyRoute => GoRouteData.$route(
  path: '/driver/account/settings/privacy',
  name: 'DriverPrivacyPolicy',
  hasOverriddenOnExit: false,
  factory: $DriverPrivacyPolicyRoute._fromState,
);

mixin $DriverPrivacyPolicyRoute on GoRouteData {
  static DriverPrivacyPolicyRoute _fromState(GoRouterState state) =>
      const DriverPrivacyPolicyRoute();

  @override
  String get location =>
      GoRouteData.$location('/driver/account/settings/privacy');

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

RouteBase get $driverHelpAndSupportRoute => GoRouteData.$route(
  path: '/driver/account/settings/help',
  name: 'DriverHelpAndSupport',
  hasOverriddenOnExit: false,
  factory: $DriverHelpAndSupportRoute._fromState,
);

mixin $DriverHelpAndSupportRoute on GoRouteData {
  static DriverHelpAndSupportRoute _fromState(GoRouterState state) =>
      const DriverHelpAndSupportRoute();

  @override
  String get location => GoRouteData.$location('/driver/account/settings/help');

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

RouteBase get $driverDeleteAccountRoute => GoRouteData.$route(
  path: '/driver/account/settings/security/delete-account',
  name: 'DriverDeleteAccount',
  hasOverriddenOnExit: false,
  factory: $DriverDeleteAccountRoute._fromState,
);

mixin $DriverDeleteAccountRoute on GoRouteData {
  static DriverDeleteAccountRoute _fromState(GoRouterState state) =>
      const DriverDeleteAccountRoute();

  @override
  String get location =>
      GoRouteData.$location('/driver/account/settings/security/delete-account');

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
