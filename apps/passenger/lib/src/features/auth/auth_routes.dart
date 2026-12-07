import 'package:design_system/design_system.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:passenger/src/features/auth/presentation/pages/reset_password_confirm_page.dart';
import 'package:passenger/src/features/auth/presentation/pages/sign_in_page.dart';
import 'package:passenger/src/features/auth/presentation/pages/sign_up_page.dart';
import 'package:passenger/src/features/auth/presentation/pages/verify_otp_page.dart';
import 'package:passenger/src/features/home/home_routes.dart';

part 'auth_routes.g.dart';

abstract final class AuthRoutes {
  static const String root = 'AuthRoot';
  static const String rootPath = '/';
  static const String signin = 'Signin';
  static const String signinPath = '/auth/signin';
  static const String signup = 'Signup';
  static const String signupPath = '/auth/signup';
  static const String forgotPassword = 'ForgotPassword';
  static const String forgotPasswordPath = '/auth/forgotpassword';
  static const String verifyOtp = 'VerifyOtp';
  static const String verifyOtpPath = '/auth/verifyotp';
  static const String resetPasswordConfirm = 'ResetPasswordConfirm';
  static const String resetPasswordConfirmPath = '/auth/resetpassword';
}

List<RouteBase> get authRoutes => $appRoutes;

String? authRootRedirect(Uri uri) {
  return uri.path == AuthRoutes.rootPath ? HomeRoutes.fullHomePath : null;
}

final class VerifyOtpRouteExtra {
  const VerifyOtpRouteExtra({
    required this.email,
    this.isForgotPassword = false,
  });

  final String email;
  final bool isForgotPassword;
}

final class ResetPasswordConfirmRouteExtra {
  const ResetPasswordConfirmRouteExtra({required this.email, this.code = ''});

  final String email;
  final String code;
}

@TypedGoRoute<AuthRootRoute>(path: AuthRoutes.rootPath, name: AuthRoutes.root)
class AuthRootRoute extends GoRouteData with $AuthRootRoute {
  const AuthRootRoute();

  @override
  String? redirect(BuildContext context, GoRouterState state) =>
      authRootRedirect(state.uri);

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const SizedBox.shrink();
}

@TypedGoRoute<SignInRoute>(path: AuthRoutes.signinPath, name: AuthRoutes.signin)
class SignInRoute extends GoRouteData with $SignInRoute {
  const SignInRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: SignInPage(
          signInBloc: context.dependencies.auth.createSignInBloc(),
        ),
      );
}

@TypedGoRoute<SignUpRoute>(path: AuthRoutes.signupPath, name: AuthRoutes.signup)
class SignUpRoute extends GoRouteData with $SignUpRoute {
  const SignUpRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: SignUpPage(
          signUpBloc: context.dependencies.auth.createSignUpBloc(),
        ),
      );
}

@TypedGoRoute<ForgotPasswordRoute>(
  path: AuthRoutes.forgotPasswordPath,
  name: AuthRoutes.forgotPassword,
)
class ForgotPasswordRoute extends GoRouteData with $ForgotPasswordRoute {
  const ForgotPasswordRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: ForgotPasswordPage(
          forgotPasswordBloc: context.dependencies.auth
              .createForgotPasswordBloc(),
        ),
      );
}

@TypedGoRoute<VerifyOtpRoute>(
  path: AuthRoutes.verifyOtpPath,
  name: AuthRoutes.verifyOtp,
)
class VerifyOtpRoute extends GoRouteData with $VerifyOtpRoute {
  const VerifyOtpRoute({this.email, this.$extra});

  final String? email;
  final Object? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final (resolvedEmail, isForgotPassword) = switch ($extra) {
      final VerifyOtpRouteExtra data => (
        email ?? data.email,
        data.isForgotPassword,
      ),
      final Map<Object?, Object?> map => (
        email ?? map['email']?.toString() ?? '',
        map['isForgotPassword'] == true,
      ),
      _ => (email ?? '', false),
    };
    return AppTransitionPage<void>.push(
      key: state.pageKey,
      name: state.name,
      child: VerifyOtpPage(
        email: resolvedEmail,
        isForgotPassword: isForgotPassword,
        verifyOtpBloc: context.dependencies.auth.createVerifyOtpBloc(),
      ),
    );
  }
}

@TypedGoRoute<ResetPasswordConfirmRoute>(
  path: AuthRoutes.resetPasswordConfirmPath,
  name: AuthRoutes.resetPasswordConfirm,
)
class ResetPasswordConfirmRoute extends GoRouteData
    with $ResetPasswordConfirmRoute {
  const ResetPasswordConfirmRoute({this.$extra});

  final Object? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final (email, code) = switch ($extra) {
      final ResetPasswordConfirmRouteExtra data => (data.email, data.code),
      final Map<Object?, Object?> map => (
        map['email']?.toString() ?? '',
        map['code']?.toString() ?? '',
      ),
      _ => ('', ''),
    };
    return AppTransitionPage<void>.push(
      key: state.pageKey,
      name: state.name,
      child: ResetPasswordConfirmPage(
        email: email,
        code: code,
        resetPasswordConfirmBloc: context.dependencies.auth
            .createResetPasswordConfirmBloc(),
      ),
    );
  }
}
