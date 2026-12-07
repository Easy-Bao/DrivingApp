import 'package:chat/chat.dart';
import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/navigation/app_routes.dart';
import 'package:driver/src/core/config/env_config.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

part 'chat_routes.g.dart';

abstract final class ChatRoutes {
  static const String chat = 'Chat';
  static const String chatPath = 'dashboard/driver-chat';
  static const String fullChatPath = '${AppRoutes.driverModulePath}$chatPath';
}

List<RouteBase> get chatRoutes => $appRoutes;

final class DriverChatRouteExtra {
  const DriverChatRouteExtra({
    required this.roomId,
    required this.userId,
    this.peerId,
    this.peerName,
  });

  final String roomId;
  final String userId;
  final String? peerId;
  final String? peerName;
}

@TypedGoRoute<DriverChatRoute>(
  path: ChatRoutes.fullChatPath,
  name: ChatRoutes.chat,
)
class DriverChatRoute extends GoRouteData with $DriverChatRoute {
  const DriverChatRoute({this.$extra});

  final Object? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final (roomId, userId, peerId, peerName) = switch ($extra) {
      DriverChatRouteExtra(
        :final roomId,
        :final userId,
        :final peerId,
        :final peerName,
      ) =>
        (
          _asNonEmptyString(roomId),
          _asNonEmptyString(userId),
          _asNonEmptyString(peerId),
          _asNonEmptyString(peerName),
        ),
      _ => _parseLegacyExtra($extra),
    };

    final Widget child = roomId == null || userId == null
        ? const _ChatUnavailablePage()
        : ChatPage(
            roomId: roomId,
            userId: userId,
            peerId: peerId,
            peerName: peerName,
            chatRepositoryFactory: context.dependencies.chat.repositoryFactory,
            chatUriBuilder: (id) => EnvConfig.webSocketBaseUri.replace(
              path: '/api/v1/chat/ws',
              queryParameters: {'roomId': id},
            ),
            config: ChatPageConfig.driver,
            onBack: () => context.pop(),
          );

    return AppTransitionPage<void>.push(
      key: state.pageKey,
      name: state.name,
      child: child,
    );
  }
}

(String?, String?, String?, String?) _parseLegacyExtra(Object? value) {
  final extra = SafeRouteExtra.asMap(value);
  return (
    _asNonEmptyString(extra['roomId']),
    _asNonEmptyString(extra['userId']),
    _asNonEmptyString(extra['peerId']),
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
