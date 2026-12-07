import 'package:chat/chat.dart';
import 'package:dio/dio.dart';
import 'package:foundation/foundation.dart';

final class ChatDependencies {
  ChatDependencies({
    required this._dio,
    required this._tokenProvider,
    required this._networkAvailability,
  });

  final Dio Function() _dio;
  final RefreshableTokenProvider Function() _tokenProvider;
  final NetworkAvailabilityCoordinator _networkAvailability;

  late final ChatRepositoryFactory repositoryFactory =
      DefaultChatRepositoryFactory(
        httpClient: _dio(),
        tokenProvider: _tokenProvider().getToken,
        refreshTokenProvider: _tokenProvider().refreshAccessToken,
        networkAvailability: _networkAvailability,
      );
}
