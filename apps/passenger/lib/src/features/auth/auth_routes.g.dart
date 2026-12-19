// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [
  $authRootRoute,
  $signInRoute,
  $signUpRoute,
  $forgotPasswordRoute,
  $verifyOtpRoute,
  $resetPasswordConfirmRoute,
];

RouteBase get $authRootRoute => GoRouteData.$route(
  path: '/',
  name: 'AuthRoot',
  hasOverriddenOnExit: false,
  factory: $AuthRootRoute._fromState,
);

mixin $AuthRootRoute on GoRouteData {
  static AuthRootRoute _fromState(GoRouterState state) => const AuthRootRoute();

  @override
  String get location => GoRouteData.$location('/');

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

RouteBase get $signInRoute => GoRouteData.$route(
  path: '/auth/signin',
  name: 'Signin',
  hasOverriddenOnExit: false,
  factory: $SignInRoute._fromState,
);

mixin $SignInRoute on GoRouteData {
  static SignInRoute _fromState(GoRouterState state) => const SignInRoute();

  @override
  String get location => GoRouteData.$location('/auth/signin');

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

RouteBase get $signUpRoute => GoRouteData.$route(
  path: '/auth/signup',
  name: 'Signup',
  hasOverriddenOnExit: false,
  factory: $SignUpRoute._fromState,
);

mixin $SignUpRoute on GoRouteData {
  static SignUpRoute _fromState(GoRouterState state) =>
      SignUpRoute($extra: state.extra as GoogleSignUpDraft?);

  SignUpRoute get _self => this as SignUpRoute;

  @override
  String get location => GoRouteData.$location('/auth/signup');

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

RouteBase get $forgotPasswordRoute => GoRouteData.$route(
  path: '/auth/forgotpassword',
  name: 'ForgotPassword',
  hasOverriddenOnExit: false,
  factory: $ForgotPasswordRoute._fromState,
);

mixin $ForgotPasswordRoute on GoRouteData {
  static ForgotPasswordRoute _fromState(GoRouterState state) =>
      const ForgotPasswordRoute();

  @override
  String get location => GoRouteData.$location('/auth/forgotpassword');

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

RouteBase get $verifyOtpRoute => GoRouteData.$route(
  path: '/auth/verifyotp',
  name: 'VerifyOtp',
  hasOverriddenOnExit: false,
  factory: $VerifyOtpRoute._fromState,
);

mixin $VerifyOtpRoute on GoRouteData {
  static VerifyOtpRoute _fromState(GoRouterState state) => VerifyOtpRoute(
    email: state.uri.queryParameters['email'],
    $extra: state.extra as VerifyOtpRouteExtra?,
  );

  VerifyOtpRoute get _self => this as VerifyOtpRoute;

  @override
  String get location => GoRouteData.$location(
    '/auth/verifyotp',
    queryParams: {if (_self.email != null) 'email': _self.email},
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

RouteBase get $resetPasswordConfirmRoute => GoRouteData.$route(
  path: '/auth/resetpassword',
  name: 'ResetPasswordConfirm',
  hasOverriddenOnExit: false,
  factory: $ResetPasswordConfirmRoute._fromState,
);

mixin $ResetPasswordConfirmRoute on GoRouteData {
  static ResetPasswordConfirmRoute _fromState(GoRouterState state) =>
      ResetPasswordConfirmRoute(
        $extra: state.extra as ResetPasswordConfirmRouteExtra?,
      );

  ResetPasswordConfirmRoute get _self => this as ResetPasswordConfirmRoute;

  @override
  String get location => GoRouteData.$location('/auth/resetpassword');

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
