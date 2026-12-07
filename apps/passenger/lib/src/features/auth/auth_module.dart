import 'package:design_system/design_system.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/features/auth/auth_routes.dart';
import 'package:passenger/src/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:passenger/src/features/auth/presentation/pages/reset_password_confirm_page.dart';
import 'package:passenger/src/features/auth/presentation/pages/sign_in_page.dart';
import 'package:passenger/src/features/auth/presentation/pages/sign_up_page.dart';
import 'package:passenger/src/features/auth/presentation/pages/verify_otp_page.dart';

class AuthModule extends Module {
  @override
  List<ModularRoute> get routes => [
    ChildRoute(
      name: AuthRoutes.root,
      AuthRoutes.rootPath,
      child: (context, GoRouterState state) => const SizedBox.shrink(),
      guards: [GuardFn((_, state) => authRootRedirect(state.uri))],
    ),
    ChildRoute(
      name: AuthRoutes.signin,
      AuthRoutes.signinPath,
      child: (context, GoRouterState state) =>
          SignInPage(signInBloc: context.dependencies.auth.createSignInBloc()),
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
    ChildRoute(
      name: AuthRoutes.signup,
      AuthRoutes.signupPath,
      child: (context, GoRouterState state) =>
          SignUpPage(signUpBloc: context.dependencies.auth.createSignUpBloc()),
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
    ChildRoute(
      name: AuthRoutes.forgotPassword,
      AuthRoutes.forgotPasswordPath,
      child: (context, GoRouterState state) => ForgotPasswordPage(
        forgotPasswordBloc: context.dependencies.auth
            .createForgotPasswordBloc(),
      ),
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
    ChildRoute(
      name: AuthRoutes.verifyOtp,
      AuthRoutes.verifyOtpPath,
      child: (context, GoRouterState state) {
        final extra = state.extra is Map ? state.extra as Map : {};
        final email =
            (state.uri.queryParameters['email'] ??
                extra['email']?.toString()) ??
            '';
        final isForgotPassword = extra['isForgotPassword'] == true;
        return VerifyOtpPage(
          email: email,
          isForgotPassword: isForgotPassword,
          verifyOtpBloc: context.dependencies.auth.createVerifyOtpBloc(),
        );
      },
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
    ChildRoute(
      name: AuthRoutes.resetPasswordConfirm,
      AuthRoutes.resetPasswordConfirmPath,
      child: (context, GoRouterState state) {
        final extra = state.extra is Map ? state.extra as Map : {};
        final email = extra['email']?.toString() ?? '';
        final code = extra['code']?.toString() ?? '';
        return ResetPasswordConfirmPage(
          email: email,
          code: code,
          resetPasswordConfirmBloc: context.dependencies.auth
              .createResetPasswordConfirmBloc(),
        );
      },
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
  ];
}
