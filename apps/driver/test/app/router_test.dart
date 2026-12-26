import 'package:driver/src/app/router.dart';
import 'package:driver/src/features/active_ride/active_ride_routes.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:driver/src/features/chat/chat_routes.dart';
import 'package:driver/src/features/dashboard/dashboard_routes.dart';
import 'package:driver/src/features/earnings/earnings_routes.dart';
import 'package:driver/src/features/notifications/notifications_routes.dart';
import 'package:driver/src/features/performance/performance_routes.dart';
import 'package:driver/src/features/profile/profile_routes.dart';
import 'package:driver/src/features/ride_history/ride_history_routes.dart';
import 'package:driver/src/features/settings/settings_routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('ignores the first page requested by another app', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/auth/signup';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

    final router = createAppRouter(debugLogDiagnostics: false);
    addTearDown(router.dispose);

    expect(
      router.routeInformationProvider.value.uri.path,
      AuthRoutes.signinPath,
    );
  });

  test('registers all driver routes with unique paths across feature libraries', () {
    final allPaths = <String>[];
    final allNames = <String>[];

    void collect(List<RouteBase> routes, String parentPath) {
      for (final route in routes) {
        switch (route) {
          case GoRoute(:final path, :final name, :final routes):
            final resolved = path.startsWith('/')
                ? path
                : '${parentPath.endsWith('/') ? parentPath : '$parentPath/'}$path';
            allPaths.add(resolved);
            if (name != null) allNames.add(name);
            collect(routes, resolved);
          case StatefulShellRoute(:final branches):
            for (final branch in branches) {
              collect(branch.routes, parentPath);
            }
          case ShellRoute(:final routes):
            collect(routes, parentPath);
        }
      }
    }

    collect(driverAppRoutes, '');

    expect(
      allPaths.toSet().length,
      allPaths.length,
      reason: 'Duplicate paths found: $allPaths',
    );
    expect(
      allNames.toSet().length,
      allNames.length,
      reason: 'Duplicate names found: $allNames',
    );

    final router = createAppRouter(debugLogDiagnostics: false);
    addTearDown(router.dispose);

    expect(
      router.namedLocation(AuthRoutes.signin),
      const SignInRoute().location,
    );
    expect(
      router.namedLocation(
        AuthRoutes.signin,
        queryParameters: const {'expired': '1'},
      ),
      const SignInRoute(sessionExpired: true).location,
    );
    expect(
      router.namedLocation(AuthRoutes.signUp),
      const SignUpRoute().location,
    );
    expect(
      router.namedLocation(AuthRoutes.forgotPassword),
      const ForgotPasswordRoute().location,
    );
    expect(
      router.namedLocation(AuthRoutes.resetPassword),
      const ResetPasswordRoute().location,
    );
    expect(
      router.namedLocation(DashboardRoutes.dashboard),
      const DashboardRoute().location,
    );
    expect(
      router.namedLocation(RideHistoryRoutes.tripHistory),
      const TripHistoryRoute().location,
    );
    expect(
      router.namedLocation(
        RideHistoryRoutes.tripDetail,
        pathParameters: const {'rideId': 'ride-42'},
      ),
      const TripDetailRoute(rideId: 'ride-42').location,
    );
    expect(
      router.namedLocation(EarningsRoutes.earnings),
      const EarningsRoute().location,
    );
    expect(
      router.namedLocation(ProfileRoutes.account),
      const AccountRoute().location,
    );
    expect(
      router.namedLocation(ProfileRoutes.personalDetails),
      const DriverPersonalDetailsRoute().location,
    );
    expect(
      router.namedLocation(ProfileRoutes.vehicleInformation),
      const DriverVehicleInformationRoute().location,
    );
    expect(
      router.namedLocation(ProfileRoutes.documents),
      const DriverDocumentsRoute().location,
    );
    expect(
      router.namedLocation(ActiveRideRoutes.trip),
      const DriverTripRoute().location,
    );
    expect(
      router.namedLocation(ChatRoutes.chat),
      const DriverChatRoute().location,
    );
    expect(
      router.namedLocation(NotificationsRoutes.notifications),
      const DriverNotificationsRoute().location,
    );
    expect(
      router.namedLocation(PerformanceRoutes.performance),
      const DriverPerformanceRoute().location,
    );
    expect(
      router.namedLocation(SettingsRoutes.terms),
      const DriverTermsOfServiceRoute().location,
    );
    expect(
      router.namedLocation(SettingsRoutes.privacy),
      const DriverPrivacyPolicyRoute().location,
    );
    expect(
      router.namedLocation(SettingsRoutes.help),
      const DriverHelpAndSupportRoute().location,
    );
    expect(
      router.namedLocation(SettingsRoutes.changePassword),
      const DriverChangePasswordRoute().location,
    );
  });
}
