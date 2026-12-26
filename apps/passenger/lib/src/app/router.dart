import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/navigation/shell_routes.dart';
import 'package:passenger/src/features/active_ride/active_ride_routes.dart';
import 'package:passenger/src/features/auth/auth_routes.dart';
import 'package:passenger/src/features/booking/booking_routes.dart';
import 'package:passenger/src/features/chat/chat_routes.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/profile/profile_routes.dart';
import 'package:passenger/src/features/ride_history/ride_history_routes.dart';
import 'package:passenger/src/features/saved_places/saved_places_routes.dart';
import 'package:passenger/src/features/settings/settings_routes.dart';

List<RouteBase> get passengerAppRoutes => <RouteBase>[
  ...authRoutes,
  ...rideHistoryRoutes,
  ...activeRideRoutes,
  ...bookingRoutes,
  ...savedPlacesRoutes,
  ...chatRoutes,
  ...profileRoutes,
  ...settingsRoutes,
  ...passengerShellRoutes,
];

GoRouter createAppRouter({
  String initialLocation = HomeRoutes.fullHomePath,
  List<NavigatorObserver>? observers,
  bool debugLogDiagnostics = kDebugMode,
}) => GoRouter(
  initialLocation: initialLocation,
  overridePlatformDefaultLocation: true,
  routes: passengerAppRoutes,
  observers: observers,
  debugLogDiagnostics: debugLogDiagnostics,
);
