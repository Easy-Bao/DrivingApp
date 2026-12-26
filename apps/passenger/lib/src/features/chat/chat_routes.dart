import 'dart:async';

import 'package:chat/chat.dart';
import 'package:design_system/design_system.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/navigation/app_routes.dart';
import 'package:passenger/src/app/navigation/safe_navigation.dart';
import 'package:passenger/src/core/config/env_config.dart';
import 'package:passenger/src/features/driver_profile/presentation/widgets/driver_photo.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/settings/website_pages.dart';
import 'package:shared_pages/shared_pages.dart';

part 'chat_routes.g.dart';

abstract final class ChatRoutes {
  static const String driverChat = 'DriverChat';
  static const String driverChatPath = 'activity/driver-chat';
  static const String fullDriverChatPath =
      '${AppRoutes.passengerModulePath}$driverChatPath';
}

List<RouteBase> get chatRoutes => $appRoutes;

extension ChatRouterState on GoRouter {
  bool isChatOpen(String roomId) {
    if (routerDelegate.currentConfiguration.isEmpty) return false;
    final current = state;
    final extra = current.extra;
    return current.uri.path == ChatRoutes.fullDriverChatPath &&
        extra is DriverChatRouteExtra &&
        extra.roomId.trim() == roomId.trim();
  }
}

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

  final DriverChatRouteExtra? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final data = $extra;
    final roomId = _asNonEmptyString(data?.roomId);
    final userId = _asNonEmptyString(data?.userId);

    final child = roomId == null || userId == null
        ? const _ChatUnavailablePage()
        : ChatPage(
            roomId: roomId,
            userId: userId,
            peerId: _asNonEmptyString(data?.peerId),
            token: _asNonEmptyString(data?.token),
            peerName: _asNonEmptyString(data?.peerName),
            chatRepositoryFactory: context.dependencies.chat.repositoryFactory,
            chatUriBuilder: (id) => EnvConfig.webSocketBaseUri.replace(
              path: '/api/v1/chat/ws',
              queryParameters: {'roomId': id},
            ),
            config: ChatPageConfig.passenger,
            onShown: () => unawaited(
              context.dependencies.pushPresenter.clear('chat-$roomId'),
            ),
            peerAvatarBuilder: (peerId, initials) =>
                DriverPhoto(driverId: peerId, size: 38, fallback: initials),
            onBack: () => context.popOrGoRoute(const HomeRoute()),
            onContactSupport: () =>
                openWebsitePage(context, AppWebsitePage.passengerHelp),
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

class const _ChatUnavailablePage() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => context.popOrGoRoute(const HomeRoute()),
          style: AppQuietInteraction.iconButtonStyle(
            colors,
            foregroundColor: colors.onSurface,
          ),
          icon: const AppIcon(AppIcons.arrowLeft),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: AppIcon(
                        AppIcons.messageCircleOff,
                        size: 22,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'This conversation is unavailable. Return to the trip and try again.',
                    textAlign: TextAlign.center,
                    style: context.textStyles.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
