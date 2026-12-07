import 'package:chat/chat.dart';
import 'package:design_system/design_system.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/navigation/app_routes.dart';
import 'package:passenger/src/core/config/env_config.dart';

part 'chat_routes.g.dart';

abstract final class ChatRoutes {
  static const String driverChat = 'DriverChat';
  static const String driverChatPath = 'activity/driver-chat';
  static const String fullDriverChatPath =
      '${AppRoutes.passengerModulePath}$driverChatPath';
}

List<RouteBase> get chatRoutes => $appRoutes;

final class DriverChatRouteExtra {
  const DriverChatRouteExtra({
    required this.roomId,
    required this.userId,
    this.peerId,
    this.token,
    this.peerName,
  });

  final String roomId;
  final String userId;
  final String? peerId;
  final String? token;
  final String? peerName;
}

@TypedGoRoute<DriverChatRoute>(
  path: ChatRoutes.fullDriverChatPath,
  name: ChatRoutes.driverChat,
)
class DriverChatRoute extends GoRouteData with $DriverChatRoute {
  const DriverChatRoute({this.$extra});

  final Object? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final (roomId, userId, peerId, token, peerName) = switch ($extra) {
      final DriverChatRouteExtra data => (
        _asNonEmptyString(data.roomId),
        _asNonEmptyString(data.userId),
        _asNonEmptyString(data.peerId),
        _asNonEmptyString(data.token),
        _asNonEmptyString(data.peerName),
      ),
      _ => _fromLegacyExtra($extra),
    };

    final child = roomId == null || userId == null
        ? const _ChatUnavailablePage()
        : ChatPage(
            roomId: roomId,
            userId: userId,
            peerId: peerId,
            token: token,
            peerName: peerName,
            chatRepositoryFactory: context.dependencies.chat.repositoryFactory,
            chatUriBuilder: (id) => EnvConfig.webSocketBaseUri.replace(
              path: '/api/v1/chat/ws',
              queryParameters: {'roomId': id},
            ),
            config: ChatPageConfig.passenger,
            onBack: () => context.pop(),
          );

    return AppTransitionPage<void>.push(
      key: state.pageKey,
      name: state.name,
      child: child,
    );
  }
}

(String?, String?, String?, String?, String?) _fromLegacyExtra(Object? value) {
  final extra = SafeRouteExtra.asMap(value);
  return (
    _asNonEmptyString(extra['roomId']),
    _asNonEmptyString(extra['userId']),
    _asNonEmptyString(extra['peerId']),
    _asNonEmptyString(extra['token']),
    _asNonEmptyString(extra['peerName']),
  );
}

String? _asNonEmptyString(Object? value) {
  if (value is! String) return null;
  final text = value.trim();
  return text.isEmpty ? null : text;
}

class const _ChatUnavailablePage() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xxl),
          child: Text(
            'This conversation is unavailable. Return to the trip and try again.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
