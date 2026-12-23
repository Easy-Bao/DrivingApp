import 'dart:async';

import 'package:chat/chat.dart';
import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/navigation/app_routes.dart';
import 'package:driver/src/core/config/env_config.dart';
import 'package:driver/src/features/dashboard/dashboard_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

part 'chat_routes.g.dart';

abstract final class ChatRoutes {
  static const String chat = 'Chat';
  static const String chatPath = 'dashboard/driver-chat';
  static const String fullChatPath = '${AppRoutes.driverModulePath}$chatPath';
}

List<RouteBase> get chatRoutes => $appRoutes;

extension ChatRouterState on GoRouter {
  bool isChatOpen(String roomId) {
    if (routerDelegate.currentConfiguration.isEmpty) return false;
    final current = state;
    final extra = current.extra;
    return current.uri.path == ChatRoutes.fullChatPath &&
        extra is DriverChatRouteExtra &&
        extra.roomId.trim() == roomId.trim();
  }
}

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

  final DriverChatRouteExtra? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final data = $extra;
    final roomId = _asNonEmptyString(data?.roomId);
    final userId = _asNonEmptyString(data?.userId);

    final Widget child = roomId == null || userId == null
        ? const _ChatUnavailablePage()
        : ChatPage(
            roomId: roomId,
            userId: userId,
            peerId: _asNonEmptyString(data?.peerId),
            peerName: _asNonEmptyString(data?.peerName),
            chatRepositoryFactory: context.dependencies.chat.repositoryFactory,
            chatUriBuilder: (id) => EnvConfig.webSocketBaseUri.replace(
              path: '/api/v1/chat/ws',
              queryParameters: {'roomId': id},
            ),
            config: ChatPageConfig.driver,
            onShown: () => unawaited(
              context.dependencies.pushPresenter.clear('chat-$roomId'),
            ),
            onBack: () => _popOrDashboard(context),
          );

    return AppTransitionPage<void>.push(
      key: state.pageKey,
      name: state.name,
      child: child,
    );
  }
}

String? _asNonEmptyString(String? value) {
  if (value == null) return null;
  final text = value.trim();
  return text.isEmpty ? null : text;
}

void _popOrDashboard(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    const DashboardRoute().go(context);
  }
}

class const _ChatUnavailablePage() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.canvasColor,
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          style: AppQuietInteraction.iconButtonStyle(context.colorScheme),
          onPressed: () => _popOrDashboard(context),
          icon: const AppIcon(AppIcons.arrowLeft),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Text(
              'This conversation is unavailable. Return to the trip and try again.',
              textAlign: TextAlign.center,
              style: context.textStyles.bodyMedium?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
