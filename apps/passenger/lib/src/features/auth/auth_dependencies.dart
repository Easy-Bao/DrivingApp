import 'package:dio/dio.dart';
import 'package:foundation/foundation.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:passenger/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:passenger/src/features/auth/presentation/bloc/forgot_password/forgot_password_bloc.dart';
import 'package:passenger/src/features/auth/presentation/bloc/reset_password_confirm/reset_password_confirm_bloc.dart';
import 'package:passenger/src/features/auth/presentation/bloc/sign_in/sign_in_bloc.dart';
import 'package:passenger/src/features/auth/presentation/bloc/sign_up/sign_up_bloc.dart';
import 'package:passenger/src/features/auth/presentation/bloc/verify_otp/verify_otp_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class AuthDependencies {
  AuthDependencies({
    required this._dio,
    required this._sessionStore,
    required this._preferences,
  });

  final Dio Function() _dio;
  final SessionStore _sessionStore;
  final SharedPreferences _preferences;

  late final AuthRemoteDataSource remoteDataSource = AuthRemoteDataSourceImpl(
    _dio(),
  );

  late final AuthRepository repository = AuthRepositoryImpl(
    remoteDataSource: remoteDataSource,
    secureSessionService: _sessionStore,
    preferences: _preferences,
  );

  late final GoogleIdTokenSource googleIdTokenSource =
      PluginGoogleIdTokenSource();

  SignInBloc createSignInBloc() =>
      SignInBloc(repository, googleIdTokenSource: googleIdTokenSource);

  SignUpBloc createSignUpBloc() => SignUpBloc(repository);

  VerifyOtpBloc createVerifyOtpBloc() => VerifyOtpBloc(repository);

  ForgotPasswordBloc createForgotPasswordBloc() =>
      ForgotPasswordBloc(repository);

  ResetPasswordConfirmBloc createResetPasswordConfirmBloc() =>
      ResetPasswordConfirmBloc(repository);
}
