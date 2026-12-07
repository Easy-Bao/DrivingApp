import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/features/active_ride/active_ride_routes.dart';
import 'package:passenger/src/features/active_ride/presentation/pages/track_driver_page.dart';
import 'package:passenger/src/features/active_ride/presentation/pages/track_driver_page_loader.dart';

class ActiveRideModule._() {
  static List<ModularRoute> routes({
    required void Function(BuildContext context) onRideTerminated,
  }) => [
    ChildRoute(
      name: ActiveRideRoutes.trackDriver,
      ActiveRideRoutes.trackDriverPath,
      child: (context, GoRouterState state) {
        final dependencies = context.dependencies;
        final extra = state.extra;
        final ride = switch (extra) {
          final RideSnapshot snapshot => snapshot,
          final Map payload => RideSnapshot.fromJson(
            Map<String, dynamic>.from(payload),
          ),
          _ => null,
        };
        if (ride == null) {
          return TrackDriverPageLoader(
            rideId: extra is String ? extra : null,
            trackRepository: dependencies.activeRide.trackRepository,
            chatRepositoryFactory: dependencies.chat.repositoryFactory,
            sessionService: dependencies.sessionStore,
            lifecycleCoordinator: dependencies.lifecycleCoordinator,
            onRideTerminated: () => onRideTerminated(context),
            realtimeClient: dependencies.realtimeClient,
          );
        }
        return TrackDriverPage(
          ride: ride,
          trackRepository: dependencies.activeRide.trackRepository,
          chatRepositoryFactory: dependencies.chat.repositoryFactory,
          sessionService: dependencies.sessionStore,
          lifecycleCoordinator: dependencies.lifecycleCoordinator,
          onRideTerminated: () => onRideTerminated(context),
          realtimeClient: dependencies.realtimeClient,
        );
      },
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
  ];
}
