import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:passenger/src/app/router.dart';
import 'package:passenger/src/features/active_ride/active_ride_routes.dart';
import 'package:passenger/src/features/auth/auth_routes.dart';
import 'package:passenger/src/features/booking/booking_routes.dart';
import 'package:passenger/src/features/chat/chat_routes.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/inbox/inbox_routes.dart';
import 'package:passenger/src/features/profile/profile_routes.dart';
import 'package:passenger/src/features/ride_history/ride_history_routes.dart';
import 'package:passenger/src/features/saved_places/saved_places_routes.dart';
import 'package:passenger/src/features/settings/settings_routes.dart';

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
      HomeRoutes.fullHomePath,
    );
  });

  test('registers all passenger routes with unique paths across feature libraries', () {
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

    collect(passengerAppRoutes, '');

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
      router.namedLocation(AuthRoutes.root),
      const AuthRootRoute().location,
    );
    expect(
      router.namedLocation(AuthRoutes.signin),
      const SignInRoute().location,
    );
    expect(
      router.namedLocation(AuthRoutes.signup),
      const SignUpRoute().location,
    );
    expect(
      router.namedLocation(AuthRoutes.forgotPassword),
      const ForgotPasswordRoute().location,
    );
    expect(
      router.namedLocation(AuthRoutes.verifyOtp),
      const VerifyOtpRoute().location,
    );
    expect(
      router.namedLocation(AuthRoutes.resetPasswordConfirm),
      const ResetPasswordConfirmRoute().location,
    );
    expect(router.namedLocation(HomeRoutes.home), const HomeRoute().location);
    expect(
      router.namedLocation(RideHistoryRoutes.rideHistory),
      const RideHistoryRoute().location,
    );
    expect(
      router.namedLocation(InboxRoutes.inbox),
      const InboxRoute().location,
    );
    expect(
      router.namedLocation(ProfileRoutes.account),
      const AccountRoute().location,
    );
    expect(
      router.namedLocation(ProfileRoutes.profileInfo),
      const ProfileInfoRoute().location,
    );
    expect(
      router.namedLocation(ActiveRideRoutes.trackDriver),
      const TrackDriverRoute().location,
    );
    expect(
      router.namedLocation(BookingRoutes.searchDestination),
      const SearchDestinationRoute().location,
    );
    expect(
      router.namedLocation(BookingRoutes.destinationMap),
      const DestinationMapRoute().location,
    );
    expect(
      router.namedLocation(BookingRoutes.mapPin),
      const MapPinRoute.pickup().location,
    );
    expect(
      router.namedLocation(BookingRoutes.rideSelection),
      const RideSelectionRoute().location,
    );
    expect(
      router.namedLocation(BookingRoutes.findingDriver),
      const FindingDriverRoute().location,
    );
    expect(
      router.namedLocation(ChatRoutes.driverChat),
      const DriverChatRoute().location,
    );
    expect(
      router.namedLocation(SavedPlacesRoutes.places),
      const SavedPlacesRoute().location,
    );
    expect(
      router.namedLocation(SavedPlacesRoutes.addCategory),
      const AddCategoryRoute().location,
    );
    expect(
      router.namedLocation(RideHistoryRoutes.rideDetails),
      const RideDetailsRoute().location,
    );
    expect(
      router.namedLocation(RideHistoryRoutes.passengerRating),
      const PassengerRatingRoute().location,
    );
    expect(
      router.namedLocation(RideHistoryRoutes.tripCompletion),
      const TripCompletionRoute().location,
    );
    expect(
      router.namedLocation(SettingsRoutes.terms),
      const TermsOfServiceRoute().location,
    );
    expect(
      router.namedLocation(SettingsRoutes.privacy),
      const PrivacyPolicyRoute().location,
    );
    expect(
      router.namedLocation(SettingsRoutes.help),
      const HelpAndSupportRoute().location,
    );
    expect(
      router.namedLocation(SettingsRoutes.changePassword),
      const ChangePasswordRoute().location,
    );
    expect(
      router.namedLocation(SettingsRoutes.deleteAccount),
      const DeleteAccountRoute().location,
    );
  });
}
