import 'package:driver/src/app/navigation/shell_routes.dart';
import 'package:driver/src/features/active_ride/active_ride_routes.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:driver/src/features/chat/chat_routes.dart';
import 'package:driver/src/features/credits/credits_routes.dart';
import 'package:driver/src/features/notifications/notifications_routes.dart';
import 'package:driver/src/features/performance/performance_routes.dart';
import 'package:driver/src/features/profile/profile_routes.dart';
import 'package:driver/src/features/ride_history/ride_history_routes.dart';
import 'package:driver/src/features/settings/settings_routes.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

List<RouteBase> get driverAppRoutes => <RouteBase>[
  ...authRoutes,
  ...activeRideRoutes,
  ...chatRoutes,
  ...creditsRoutes,
  ...performanceRoutes,
  ...rideHistoryRoutes,
  ...profileRoutes,
  ...settingsRoutes,
  ...notificationsRoutes,
  ...driverShellRoutes,
];

GoRouter createAppRouter({
  String initialLocation = AuthRoutes.signinPath,
  List<NavigatorObserver>? observers,
  bool debugLogDiagnostics = kDebugMode,
}) => GoRouter(
  initialLocation: initialLocation,
  overridePlatformDefaultLocation: true,
  routes: driverAppRoutes,
  observers: observers,
  debugLogDiagnostics: debugLogDiagnostics,
);
