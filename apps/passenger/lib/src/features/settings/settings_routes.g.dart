// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: unnecessary_cast

part of 'settings_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [
  $termsOfServiceRoute,
  $privacyPolicyRoute,
  $helpAndSupportRoute,
  $changePasswordRoute,
  $deleteAccountRoute,
];

RouteBase get $termsOfServiceRoute => GoRouteData.$route(
  path: '/passenger/settings/terms',
  name: 'TermsOfService',
  hasOverriddenOnExit: false,
  factory: $TermsOfServiceRoute._fromState,
);

mixin $TermsOfServiceRoute on GoRouteData {
  static TermsOfServiceRoute _fromState(GoRouterState state) =>
      const TermsOfServiceRoute();

  @override
  String get location => GoRouteData.$location('/passenger/settings/terms');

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

RouteBase get $privacyPolicyRoute => GoRouteData.$route(
  path: '/passenger/settings/privacy',
  name: 'PrivacyPolicy',
  hasOverriddenOnExit: false,
  factory: $PrivacyPolicyRoute._fromState,
);

mixin $PrivacyPolicyRoute on GoRouteData {
  static PrivacyPolicyRoute _fromState(GoRouterState state) =>
      const PrivacyPolicyRoute();

  @override
  String get location => GoRouteData.$location('/passenger/settings/privacy');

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

RouteBase get $helpAndSupportRoute => GoRouteData.$route(
  path: '/passenger/settings/help',
  name: 'HelpAndSupport',
  hasOverriddenOnExit: false,
  factory: $HelpAndSupportRoute._fromState,
);

mixin $HelpAndSupportRoute on GoRouteData {
  static HelpAndSupportRoute _fromState(GoRouterState state) =>
      const HelpAndSupportRoute();

  @override
  String get location => GoRouteData.$location('/passenger/settings/help');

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

RouteBase get $changePasswordRoute => GoRouteData.$route(
  path: '/passenger/settings/security/password',
  name: 'ChangePassword',
  hasOverriddenOnExit: false,
  factory: $ChangePasswordRoute._fromState,
);

mixin $ChangePasswordRoute on GoRouteData {
  static ChangePasswordRoute _fromState(GoRouterState state) =>
      const ChangePasswordRoute();

  @override
  String get location =>
      GoRouteData.$location('/passenger/settings/security/password');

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

RouteBase get $deleteAccountRoute => GoRouteData.$route(
  path: '/passenger/settings/security/delete-account',
  name: 'DeleteAccount',
  hasOverriddenOnExit: false,
  factory: $DeleteAccountRoute._fromState,
);

mixin $DeleteAccountRoute on GoRouteData {
  static DeleteAccountRoute _fromState(GoRouterState state) =>
      const DeleteAccountRoute();

  @override
  String get location =>
      GoRouteData.$location('/passenger/settings/security/delete-account');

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
