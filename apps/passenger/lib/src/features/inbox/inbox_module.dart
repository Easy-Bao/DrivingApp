import 'package:design_system/design_system.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/features/inbox/inbox_routes.dart';
import 'package:passenger/src/features/inbox/presentation/pages/inbox_page.dart';

class InboxModule._() {
  static List<ModularRoute> routes = [];

  static List<ModularRoute> shellRoutes = [
    ChildRoute(
      name: InboxRoutes.inbox,
      InboxRoutes.inboxPath,
      child: (context, GoRouterState state) =>
          InboxPage(inboxCubit: context.dependencies.inbox.inboxCubit),
      transition: AppTransitions.none,
      transitionDuration: Duration.zero,
    ),
  ];
}
