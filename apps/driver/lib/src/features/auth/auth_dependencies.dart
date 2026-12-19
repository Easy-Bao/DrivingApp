import 'package:dio/dio.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:driver/src/features/auth/domain/repositories/auth_repository.dart';
import 'package:driver/src/features/auth/presentation/bloc/forgot_password/forgot_password_bloc.dart';
import 'package:driver/src/features/auth/presentation/bloc/reset_password/reset_password_bloc.dart';
import 'package:driver/src/features/auth/presentation/bloc/sign_in/sign_in_bloc.dart';
import 'package:driver/src/features/auth/presentation/bloc/sign_up/sign_up_cubit.dart';
import 'package:driver/src/features/auth/presentation/bloc/verify_email/verify_email_bloc.dart';
import 'package:foundation/foundation.dart';

final class AuthDependencies {
  AuthDependencies({
    required this._dio,
    required this._sessionStore,
    required this._tokenProvider,
    this._onSignedIn,
  });

  final Dio Function() _dio;
  final SessionStore _sessionStore;
  final RefreshableTokenProvider Function() _tokenProvider;
  final void Function()? _onSignedIn;

  late final AuthRemoteDataSource remoteDataSource = AuthRemoteDataSourceImpl(
    _dio(),
  );

  late final AuthRepository repository = AuthRepositoryImpl(
    remoteDataSource: remoteDataSource,
    secureSessionService: _sessionStore,
    onSessionStarted: () {
      _tokenProvider().reset();
      _onSignedIn?.call();
    },
  );

  late final GoogleIdTokenSource googleIdTokenSource =
      PluginGoogleIdTokenSource();

  SignInBloc createSignInBloc() =>
      SignInBloc(repository, googleIdTokenSource: googleIdTokenSource);

  SignUpCubit createSignUpCubit() => SignUpCubit(repository);

  VerifyEmailBloc createVerifyEmailBloc() => VerifyEmailBloc(repository);

  ForgotPasswordBloc createForgotPasswordBloc() =>
      ForgotPasswordBloc(repository);

  ResetPasswordBloc createResetPasswordBloc() => ResetPasswordBloc(repository);
}
