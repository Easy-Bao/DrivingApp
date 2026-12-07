import 'package:design_system/design_system.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/navigation/app_routes.dart';
import 'package:passenger/src/app/navigation/shell_routes.dart';
import 'package:passenger/src/features/inbox/presentation/pages/inbox_page.dart';

abstract final class InboxRoutes {
  static const String inbox = 'Inbox';
  static const String inboxPath = 'inbox';
  static const String fullInboxPath =
      '${AppRoutes.passengerModulePath}$inboxPath';
}

class InboxRoute extends GoRouteData with $InboxRoute {
  const InboxRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.none(
        key: state.pageKey,
        name: state.name,
        child: InboxPage(inboxCubit: context.dependencies.inbox.inboxCubit),
      );
}
