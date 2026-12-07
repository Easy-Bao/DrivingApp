import 'package:dio/dio.dart';
import 'package:foundation/foundation.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/settings/data/account_security_repository.dart';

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
