import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/navigation/route_query_codecs.dart';
import 'package:driver/src/features/auth/domain/entities/google_sign_in_outcome.dart';
import 'package:driver/src/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:driver/src/features/auth/presentation/pages/reset_password_page.dart';
import 'package:driver/src/features/auth/presentation/pages/sign_in_page.dart';
import 'package:driver/src/features/auth/presentation/pages/sign_up_page.dart';
import 'package:driver/src/features/auth/presentation/pages/verify_email_page.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

part 'auth_routes.g.dart';

abstract final class AuthRoutes {
  static const String signin = 'Signin';
  static const String signinPath = '/';
  static const String signUp = 'DriverSignUp';
  static const String signUpPath = '/auth/signup';
  static const String forgotPassword = 'ForgotPassword';
  static const String forgotPasswordPath = '/auth/forgotpassword';
  static const String resetPassword = 'ResetPassword';
  static const String resetPasswordPath = '/auth/resetpassword';
  static const String verifyEmail = 'DriverVerifyEmail';
  static const String verifyEmailPath = '/auth/verifyemail';
}

List<RouteBase> get authRoutes => $appRoutes;

final class ResetPasswordRouteExtra {
  const ResetPasswordRouteExtra({required this.email});

  final String email;
}

@TypedGoRoute<SignInRoute>(path: AuthRoutes.signinPath, name: AuthRoutes.signin)
class SignInRoute extends GoRouteData with $SignInRoute {
  const SignInRoute({
    @TypedQueryParameter<bool>(
      name: 'expired',
      encoder: encodeQueryFlag,
      decoder: decodeQueryFlag,
      compare: compareQueryFlag,
    )
    this.sessionExpired = false,
  });

  final bool sessionExpired;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: SignInPage(
          signInBloc: context.dependencies.auth.createSignInBloc(),
          sessionExpired: sessionExpired,
        ),
      );
}

@TypedGoRoute<SignUpRoute>(path: AuthRoutes.signUpPath, name: AuthRoutes.signUp)
class SignUpRoute extends GoRouteData with $SignUpRoute {
  const SignUpRoute({this.$extra});

  final GoogleSignUpDraft? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: SignUpPage(
          cubit: context.dependencies.auth.createSignUpCubit(),
          googleDraft: $extra,
        ),
      );
}

final class VerifyEmailRouteExtra {
  const VerifyEmailRouteExtra({required this.email});

  final String email;
}

@TypedGoRoute<VerifyEmailRoute>(
  path: AuthRoutes.verifyEmailPath,
  name: AuthRoutes.verifyEmail,
)
class VerifyEmailRoute extends GoRouteData with $VerifyEmailRoute {
  const VerifyEmailRoute({this.$extra});

  final VerifyEmailRouteExtra? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: VerifyEmailPage(
          email: $extra?.email ?? '',
          bloc: context.dependencies.auth.createVerifyEmailBloc(),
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

@TypedGoRoute<ResetPasswordRoute>(
  path: AuthRoutes.resetPasswordPath,
  name: AuthRoutes.resetPassword,
)
class ResetPasswordRoute extends GoRouteData with $ResetPasswordRoute {
  const ResetPasswordRoute({this.$extra});

  final ResetPasswordRouteExtra? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    return AppTransitionPage<void>.push(
      key: state.pageKey,
      name: state.name,
      child: ResetPasswordPage(
        email: $extra?.email ?? '',
        resetPasswordBloc: context.dependencies.auth.createResetPasswordBloc(),
      ),
    );
  }
}
