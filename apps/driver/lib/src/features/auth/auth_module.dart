import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:driver/src/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:driver/src/features/auth/presentation/pages/reset_password_page.dart';
import 'package:driver/src/features/auth/presentation/pages/sign_in_page.dart';
import 'package:driver/src/features/auth/presentation/pages/sign_up_page.dart';
import 'package:go_router_modular/go_router_modular.dart';

class AuthModule extends Module {
  @override
  List<ModularRoute> get routes => [
    ChildRoute(
      name: AuthRoutes.signin,
      AuthRoutes.signinPath,
      child: (context, GoRouterState state) => SignInPage(
        signInBloc: context.dependencies.auth.createSignInBloc(),
        sessionExpired: state.uri.queryParameters['expired'] == '1',
      ),
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.fadeDuration,
    ),
    ChildRoute(
      name: AuthRoutes.signUp,
      AuthRoutes.signUpPath,
      child: (context, GoRouterState state) =>
          SignUpPage(cubit: context.dependencies.auth.createSignUpCubit()),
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
      name: AuthRoutes.resetPassword,
      AuthRoutes.resetPasswordPath,
      child: (context, GoRouterState state) => ResetPasswordPage(
        email: state.extra is String ? state.extra! as String : '',
        resetPasswordBloc: context.dependencies.auth.createResetPasswordBloc(),
      ),
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
  ];
}
