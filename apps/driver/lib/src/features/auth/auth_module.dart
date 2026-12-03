import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:driver/src/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:driver/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:driver/src/features/auth/presentation/bloc/forgot_password/forgot_password_bloc.dart';
import 'package:driver/src/features/auth/presentation/bloc/reset_password/reset_password_bloc.dart';
import 'package:driver/src/features/auth/presentation/bloc/sign_in/sign_in_bloc.dart';
import 'package:driver/src/features/auth/presentation/bloc/sign_up/sign_up_cubit.dart';
import 'package:driver/src/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:driver/src/features/auth/presentation/pages/reset_password_page.dart';
import 'package:driver/src/features/auth/presentation/pages/sign_in_page.dart';
import 'package:driver/src/features/auth/presentation/pages/sign_up_page.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthModule extends Module {
  @override
  void binds(Injector i) {
    i
      ..addLazySingleton<AuthRemoteDataSource>(
        (i) => AuthRemoteDataSourceImpl(i.get<Dio>()),
      )
      ..addLazySingleton<AuthRepository>(
        (i) => AuthRepositoryImpl(
          remoteDataSource: i.get<AuthRemoteDataSource>(),
          secureSessionService: i.get<SessionStore>(),
          preferences: i.get<SharedPreferences>(),
          onSessionStarted: () => i.get<RefreshableTokenProvider>().reset(),
        ),
      );
    i.add<SignInBloc>((i) => SignInBloc(i.get<AuthRepository>()));
    i.add<SignUpCubit>((i) => SignUpCubit(i.get<AuthRepository>()));
    i.add<ForgotPasswordBloc>(
      (i) => ForgotPasswordBloc(i.get<AuthRepository>()),
    );
    i.add<ResetPasswordBloc>((i) => ResetPasswordBloc(i.get<AuthRepository>()));
  }

  @override
  List<ModularRoute> get routes => [
    ChildRoute(
      name: AuthRoutes.signin,
      AuthRoutes.signinPath,
      child: (context, GoRouterState state) => SignInPage(
        signInBloc: Modular.get<SignInBloc>(),
        sessionExpired: state.uri.queryParameters['expired'] == '1',
      ),
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.fadeDuration,
    ),
    ChildRoute(
      name: AuthRoutes.signUp,
      AuthRoutes.signUpPath,
      child: (context, GoRouterState state) =>
          SignUpPage(cubit: Modular.get<SignUpCubit>()),
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
    ChildRoute(
      name: AuthRoutes.forgotPassword,
      AuthRoutes.forgotPasswordPath,
      child: (context, GoRouterState state) => ForgotPasswordPage(
        forgotPasswordBloc: Modular.get<ForgotPasswordBloc>(),
      ),
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
    ChildRoute(
      name: AuthRoutes.resetPassword,
      AuthRoutes.resetPasswordPath,
      child: (context, GoRouterState state) => ResetPasswordPage(
        email: state.extra is String ? state.extra! as String : '',
        resetPasswordBloc: Modular.get<ResetPasswordBloc>(),
      ),
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
  ];
}
