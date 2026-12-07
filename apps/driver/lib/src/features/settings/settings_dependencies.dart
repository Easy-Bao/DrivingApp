import 'package:dio/dio.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/features/settings/data/account_security_repository.dart';
import 'package:foundation/foundation.dart';

final class SettingsDependencies {
  SettingsDependencies({required this._dio, required this._sessionStore});

  final Dio Function() _dio;
  final SessionStore _sessionStore;

  late final AccountSecurityRepository accountSecurityRepository =
      AccountSecurityRepository(
        client: AccountSecurityClient(_dio()),
        sessionStore: _sessionStore,
      );
}
